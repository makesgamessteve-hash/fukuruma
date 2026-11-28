/* The co-op network link: TCP lines on the desktop (BSD sockets, Winsock), a WebSocket on the web. */
#if !defined(_WIN32) && !defined(__EMSCRIPTEN__)
#define _POSIX_C_SOURCE 200112L /* getaddrinfo under -std=c11 */
#define _DARWIN_C_SOURCE        /* (macOS: SO_NOSIGPIPE as well) */
#endif
#include "platform/net.h"

#include <stdlib.h>
#include <string.h>

#define FK_NET_BUFFER 65536 /* received bytes not yet split into lines (a longer line closes the link) */

#ifdef __EMSCRIPTEN__
#include <emscripten/websocket.h>

struct fk_net {
    EMSCRIPTEN_WEBSOCKET_T socket;
    int status;
    char *lines[256]; /* messages received, waiting for poll */
    int count;
};

static EM_BOOL on_open(int type, const EmscriptenWebSocketOpenEvent *e, void *data) {
    (void)type, (void)e;
    ((fk_net *)data)->status = FK_NET_OPEN;
    return EM_TRUE;
}

static EM_BOOL on_close(int type, const void *e, void *data) {
    (void)type, (void)e;
    ((fk_net *)data)->status = FK_NET_CLOSED;
    return EM_TRUE;
}

static EM_BOOL on_message(int type, const EmscriptenWebSocketMessageEvent *e, void *data) {
    (void)type;
    fk_net *n = data;
    if (!e->isText || n->count >= 256) return EM_TRUE; /* (a full queue drops: the lockstep asks again) */
    char *line = malloc(e->numBytes + 1);
    if (!line) return EM_TRUE;
    memcpy(line, e->data, e->numBytes);
    line[e->numBytes] = 0;
    n->lines[n->count++] = line;
    return EM_TRUE;
}

fk_net *fk_net_connect(const char *address) {
    if (!emscripten_websocket_is_supported() || strncmp(address, "ws", 2) != 0) return NULL;
    fk_net *n = calloc(1, sizeof *n);
    if (!n) return NULL;
    EmscriptenWebSocketCreateAttributes attr;
    emscripten_websocket_init_create_attributes(&attr);
    attr.url = address;
    n->socket = emscripten_websocket_new(&attr);
    if (n->socket <= 0) {
        free(n);
        return NULL;
    }
    emscripten_websocket_set_onopen_callback(n->socket, n, on_open);
    emscripten_websocket_set_onclose_callback(n->socket, n, (em_websocket_close_callback_func)on_close);
    emscripten_websocket_set_onerror_callback(n->socket, n, (em_websocket_error_callback_func)on_close);
    emscripten_websocket_set_onmessage_callback(n->socket, n, on_message);
    return n;
}

int fk_net_status(fk_net *n) { return n->status; }

bool fk_net_send(fk_net *n, const char *line) {
    return n->status == FK_NET_OPEN && emscripten_websocket_send_utf8_text(n->socket, line) == EMSCRIPTEN_RESULT_SUCCESS;
}

int fk_net_poll(fk_net *n, char **lines, int max) {
    int k = n->count < max ? n->count : max;
    memcpy(lines, n->lines, (size_t)k * sizeof *lines);
    memmove(n->lines, n->lines + k, (size_t)(n->count - k) * sizeof *lines);
    n->count -= k;
    return k;
}

void fk_net_close(fk_net *n) {
    if (!n) return;
    emscripten_websocket_close(n->socket, 1000, "bye");
    emscripten_websocket_delete(n->socket);
    for (int i = 0; i < n->count; i++) free(n->lines[i]);
    free(n);
}

#else
#ifdef _WIN32
#include <winsock2.h>
#include <ws2tcpip.h>
typedef SOCKET socket_t;
#define CLOSE_SOCKET closesocket
#define WOULD_BLOCK() (WSAGetLastError() == WSAEWOULDBLOCK)
#else
#include <errno.h>
#include <fcntl.h>
#include <netdb.h>
#include <sys/select.h>
#include <sys/socket.h>
#include <unistd.h>
typedef int socket_t;
#define INVALID_SOCKET (-1)
#define CLOSE_SOCKET close
#define WOULD_BLOCK() (errno == EAGAIN || errno == EWOULDBLOCK || errno == EINPROGRESS)
#endif

struct fk_net {
    socket_t s;
    int status;
    struct addrinfo *info, *next; /* the host's addresses, and the one to try next (localhost: ::1, then 127.0.0.1) */
    char buffer[FK_NET_BUFFER];
    int used;
};

static void fail(fk_net *n) {
    if (n->s != INVALID_SOCKET) CLOSE_SOCKET(n->s);
    n->s = INVALID_SOCKET;
    n->status = FK_NET_CLOSED;
}

/* Starts connecting to the next address that takes a connection attempt; closed when none is left. */
static void try_next(fk_net *n) {
    fail(n);
    while (n->next) {
        struct addrinfo *a = n->next;
        n->next = a->ai_next;
        n->s = socket(a->ai_family, a->ai_socktype, a->ai_protocol);
        if (n->s == INVALID_SOCKET) continue;
#ifdef _WIN32
        u_long on = 1;
        ioctlsocket(n->s, FIONBIO, &on);
#else
        fcntl(n->s, F_SETFL, fcntl(n->s, F_GETFL, 0) | O_NONBLOCK);
#ifdef SO_NOSIGPIPE
        int one = 1;
        setsockopt(n->s, SOL_SOCKET, SO_NOSIGPIPE, &one, sizeof one); /* (macOS: a closed peer is an error, not a signal) */
#endif
#endif
        if (connect(n->s, a->ai_addr, (int)a->ai_addrlen) == 0 || WOULD_BLOCK()) {
            n->status = FK_NET_CONNECTING;
            return;
        }
        fail(n);
    }
}

fk_net *fk_net_connect(const char *address) {
#ifdef _WIN32
    static bool started;
    WSADATA wsa;
    if (!started && WSAStartup(MAKEWORD(2, 2), &wsa) != 0) return NULL;
    started = true;
#endif
    const char *colon = strrchr(address, ':');
    if (!colon || colon == address || colon - address > 255 || !colon[1]) return NULL;
    char host[256];
    memcpy(host, address, (size_t)(colon - address));
    host[colon - address] = 0;
    struct addrinfo hints = {0}, *info;
    hints.ai_family = AF_UNSPEC, hints.ai_socktype = SOCK_STREAM;
    if (getaddrinfo(host, colon + 1, &hints, &info) != 0) return NULL;
    fk_net *n = calloc(1, sizeof *n);
    if (!n) {
        freeaddrinfo(info);
        return NULL;
    }
    n->s = INVALID_SOCKET;
    n->info = n->next = info;
    try_next(n);
    return n;
}

int fk_net_status(fk_net *n) {
    if (n->status != FK_NET_CONNECTING) return n->status;
    fd_set w, e;
    FD_ZERO(&w);
    FD_ZERO(&e);
    FD_SET(n->s, &w);
    FD_SET(n->s, &e);
    struct timeval none = {0, 0};
    if (select((int)n->s + 1, NULL, &w, &e, &none) <= 0) return n->status; /* still connecting */
    int err = 0;
    socklen_t len = sizeof err;
    getsockopt(n->s, SOL_SOCKET, SO_ERROR, (char *)&err, &len);
    if (err || FD_ISSET(n->s, &e)) try_next(n); /* refused there: the host's next address, if it has one */
    else n->status = FK_NET_OPEN;
    return n->status;
}

bool fk_net_send(fk_net *n, const char *line) {
    if (fk_net_status(n) != FK_NET_OPEN) return false;
    size_t len = strlen(line);
    char *out = malloc(len + 1);
    if (!out) return false;
    memcpy(out, line, len);
    out[len] = '\n';
    size_t sent = 0;
    while (sent <= len) { /* (lines are short: a full send buffer is waited out rather than queued) */
#ifdef MSG_NOSIGNAL
        long k = (long)send(n->s, out + sent, (int)(len + 1 - sent), MSG_NOSIGNAL);
#else
        long k = (long)send(n->s, out + sent, (int)(len + 1 - sent), 0);
#endif
        if (k > 0) sent += (size_t)k;
        else if (!WOULD_BLOCK()) break;
    }
    free(out);
    if (sent <= len) fail(n);
    return sent > len;
}

int fk_net_poll(fk_net *n, char **lines, int max) {
    if (fk_net_status(n) == FK_NET_OPEN) {
        for (;;) {
            long k = (long)recv(n->s, n->buffer + n->used, FK_NET_BUFFER - n->used, 0);
            if (k > 0) n->used += (int)k;
            if (k == 0 || (k < 0 && !WOULD_BLOCK())) fail(n); /* the relay closed the link */
            if (k <= 0 || n->used == FK_NET_BUFFER) break;
        }
        if (n->used == FK_NET_BUFFER && !memchr(n->buffer, '\n', FK_NET_BUFFER)) fail(n); /* a line too long */
    }
    int count = 0, start = 0;
    for (int i = 0; i < n->used && count < max; i++) {
        if (n->buffer[i] != '\n') continue;
        char *line = malloc((size_t)(i - start) + 1);
        if (!line) break;
        memcpy(line, n->buffer + start, (size_t)(i - start));
        line[i - start] = 0;
        lines[count++] = line;
        start = i + 1;
    }
    memmove(n->buffer, n->buffer + start, (size_t)(n->used - start));
    n->used -= start;
    return count;
}

void fk_net_close(fk_net *n) {
    if (!n) return;
    if (n->s != INVALID_SOCKET) CLOSE_SOCKET(n->s);
    freeaddrinfo(n->info);
    free(n);
}
#endif
