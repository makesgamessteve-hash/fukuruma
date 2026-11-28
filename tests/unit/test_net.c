/* platform/net.c: the co-op link against a listener on this machine (POSIX; Windows builds skip it). */
#if !defined(_WIN32)
#define _POSIX_C_SOURCE 200112L
#define _DARWIN_C_SOURCE /* (macOS: INADDR_LOOPBACK) */
#endif
#include <stdlib.h>
#include <string.h>

#include "platform/net.h"
#include "utest.h"

#if !defined(_WIN32)
#include <arpa/inet.h>
#include <netinet/in.h>
#include <stdio.h>
#include <sys/socket.h>
#include <unistd.h>

static int listener(int *port) {
    int s = socket(AF_INET, SOCK_STREAM, 0);
    struct sockaddr_in a = {0};
    a.sin_family = AF_INET;
    a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    bind(s, (struct sockaddr *)&a, sizeof a);
    listen(s, 1);
    socklen_t len = sizeof a;
    getsockname(s, (struct sockaddr *)&a, &len);
    *port = ntohs(a.sin_port);
    return s;
}

static int wait_open(fk_net *n) {
    for (int i = 0; i < 100000 && fk_net_status(n) == FK_NET_CONNECTING; i++) {}
    return fk_net_status(n);
}

static int poll_until(fk_net *n, char **lines, int max, int want) {
    int got = 0;
    for (int i = 0; i < 100000 && got < want; i++) got += fk_net_poll(n, lines + got, max - got);
    return got;
}

UTEST(net, lines_both_ways_and_closing) {
    int port;
    int s = listener(&port);
    char address[64];
    snprintf(address, sizeof address, "127.0.0.1:%d", port);
    fk_net *n = fk_net_connect(address);
    ASSERT_TRUE(n != NULL);
    int c = accept(s, NULL, NULL);
    ASSERT_EQ(wait_open(n), FK_NET_OPEN);
    EXPECT_TRUE(fk_net_send(n, "hello"));
    char got[16] = {0};
    EXPECT_EQ(recv(c, got, sizeof got - 1, 0), 6);
    EXPECT_STREQ(got, "hello\n");
    send(c, "a\nb\nc", 5, 0); /* two lines and the start of a third */
    char *lines[4];
    EXPECT_EQ(poll_until(n, lines, 4, 2), 2);
    EXPECT_STREQ(lines[0], "a");
    EXPECT_STREQ(lines[1], "b");
    free(lines[0]), free(lines[1]);
    send(c, "d\n", 2, 0); /* the third ends */
    EXPECT_EQ(poll_until(n, lines, 4, 1), 1);
    EXPECT_STREQ(lines[0], "cd");
    free(lines[0]);
    close(c); /* the relay goes away */
    for (int i = 0; i < 100000 && fk_net_status(n) == FK_NET_OPEN; i++) fk_net_poll(n, lines, 4);
    EXPECT_EQ(fk_net_status(n), FK_NET_CLOSED);
    EXPECT_FALSE(fk_net_send(n, "late"));
    fk_net_close(n);
    close(s);
}

UTEST(net, a_line_too_long_closes_the_link) {
    int port;
    int s = listener(&port);
    char address[64];
    snprintf(address, sizeof address, "localhost:%d", port);
    fk_net *n = fk_net_connect(address);
    int c = accept(s, NULL, NULL);
    ASSERT_EQ(wait_open(n), FK_NET_OPEN);
    char *junk = malloc(70000);
    memset(junk, 'x', 70000);
    send(c, junk, 70000, 0);
    free(junk);
    char *lines[1];
    for (int i = 0; i < 100000 && fk_net_status(n) == FK_NET_OPEN; i++) fk_net_poll(n, lines, 1);
    EXPECT_EQ(fk_net_status(n), FK_NET_CLOSED);
    fk_net_close(n);
    close(c);
    close(s);
}
#endif

UTEST(net, bad_addresses) {
    EXPECT_TRUE(fk_net_connect("no-port") == NULL);
    EXPECT_TRUE(fk_net_connect(":7777") == NULL);
    EXPECT_TRUE(fk_net_connect("host:") == NULL);
    EXPECT_TRUE(fk_net_connect("no.such.host.invalid:7777") == NULL);
    fk_net_close(NULL);
}
