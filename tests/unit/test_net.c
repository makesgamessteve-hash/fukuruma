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

#include <fcntl.h>
#include <signal.h>
#include <time.h>

static void nap(void) {
    struct timespec ms = {0, 1000000};
    nanosleep(&ms, NULL);
}

/* A listener on 127.0.0.1 (IPv4 only, like the relay), non-blocking so that no test can hang on it. */
static int listener(int *port) {
    signal(SIGPIPE, SIG_IGN);
    int s = socket(AF_INET, SOCK_STREAM, 0);
    struct sockaddr_in a = {0};
    a.sin_family = AF_INET;
    a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    bind(s, (struct sockaddr *)&a, sizeof a);
    listen(s, 1);
    socklen_t len = sizeof a;
    getsockname(s, (struct sockaddr *)&a, &len);
    *port = ntohs(a.sin_port);
    fcntl(s, F_SETFL, fcntl(s, F_GETFL, 0) | O_NONBLOCK);
    return s;
}

/* The link's other end once it has connected (within five seconds), or -1. */
static int accepted(int s, fk_net *n) {
    for (int i = 0; i < 5000; i++) {
        fk_net_status(n); /* (moves on to the host's next address when one refuses) */
        int c = accept(s, NULL, NULL);
        if (c >= 0) {
            fcntl(c, F_SETFL, fcntl(c, F_GETFL, 0) | O_NONBLOCK); /* (macOS: inherited from the listener; here the same) */
            return c;
        }
        nap();
    }
    return -1;
}

/* Reads want bytes from the link's other end (within five seconds); returns how many came. */
static int received(int c, char *to, int want) {
    int got = 0;
    for (int i = 0; i < 5000 && got < want; i++) {
        long k = (long)recv(c, to + got, (size_t)(want - got), 0);
        if (k > 0) got += (int)k;
        else nap();
    }
    return got;
}

static int wait_open(fk_net *n) {
    for (int i = 0; i < 5000 && fk_net_status(n) == FK_NET_CONNECTING; i++) nap();
    return fk_net_status(n);
}

static int poll_until(fk_net *n, char **lines, int max, int want) {
    int got = 0;
    for (int i = 0; i < 5000 && got < want; i++) {
        got += fk_net_poll(n, lines + got, max - got);
        if (got < want) nap();
    }
    return got;
}

static int wait_closed(fk_net *n) {
    char *lines[4];
    for (int i = 0; i < 5000 && fk_net_status(n) == FK_NET_OPEN; i++) {
        int k = fk_net_poll(n, lines, 4);
        while (k > 0) free(lines[--k]);
        nap();
    }
    return fk_net_status(n);
}

UTEST(net, lines_both_ways_and_closing) {
    int port;
    int s = listener(&port);
    char address[64];
    snprintf(address, sizeof address, "127.0.0.1:%d", port);
    fk_net *n = fk_net_connect(address);
    ASSERT_TRUE(n != NULL);
    int c = accepted(s, n);
    ASSERT_TRUE(c >= 0);
    ASSERT_EQ(wait_open(n), FK_NET_OPEN);
    EXPECT_TRUE(fk_net_send(n, "hello"));
    char got[16] = {0};
    EXPECT_EQ(received(c, got, 6), 6);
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
    EXPECT_EQ(wait_closed(n), FK_NET_CLOSED);
    EXPECT_FALSE(fk_net_send(n, "late"));
    fk_net_close(n);
    close(s);
}

UTEST(net, a_line_too_long_closes_the_link) {
    int port;
    int s = listener(&port);
    char address[64];
    snprintf(address, sizeof address, "localhost:%d", port); /* (where localhost is ::1 first: on to 127.0.0.1) */
    fk_net *n = fk_net_connect(address);
    ASSERT_TRUE(n != NULL);
    int c = accepted(s, n);
    ASSERT_TRUE(c >= 0);
    ASSERT_EQ(wait_open(n), FK_NET_OPEN);
    char junk[4096];
    memset(junk, 'x', sizeof junk);
    char *lines[1];
    for (int i = 0; i < 5000 && fk_net_status(n) == FK_NET_OPEN; i++) {
        if (send(c, junk, sizeof junk, 0) < 0) nap();
        fk_net_poll(n, lines, 1);
    }
    EXPECT_EQ(fk_net_status(n), FK_NET_CLOSED);
    fk_net_close(n);
    close(c);
    close(s);
}

UTEST(net, nobody_listening) {
    int port;
    int s = listener(&port);
    close(s); /* (the port is free again: refused) */
    char address[64];
    snprintf(address, sizeof address, "127.0.0.1:%d", port);
    fk_net *n = fk_net_connect(address);
    ASSERT_TRUE(n != NULL);
    EXPECT_EQ(wait_open(n), FK_NET_CLOSED);
    char *lines[1];
    EXPECT_EQ(fk_net_poll(n, lines, 1), 0);
    fk_net_close(n);
}
#endif

UTEST(net, bad_addresses) {
    EXPECT_TRUE(fk_net_connect("no-port") == NULL);
    EXPECT_TRUE(fk_net_connect(":7777") == NULL);
    EXPECT_TRUE(fk_net_connect("host:") == NULL);
    EXPECT_TRUE(fk_net_connect("127.0.0.1:no-such-service") == NULL); /* (no name lookup over the network) */
    fk_net_close(NULL);
}
