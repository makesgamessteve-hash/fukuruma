/* The co-op network link (co-op spec): one connection to the relay (tools/relay.py) carrying lines of text. On the
   desktop a TCP connection to "host:port"; on the web a WebSocket to "ws://..." or "wss://...", one message a line.
   Non-blocking: connect, then poll each frame. */
#pragma once
#include <stdbool.h>

typedef struct fk_net fk_net;

enum { FK_NET_CONNECTING = 0, FK_NET_OPEN = 1, FK_NET_CLOSED = -1 };

/* Starts connecting to address; NULL when it cannot be (a bad address, no network). */
fk_net *fk_net_connect(const char *address);
/* FK_NET_CONNECTING, FK_NET_OPEN or FK_NET_CLOSED (also after an error). */
int fk_net_status(fk_net *n);
/* Sends one line (no newline in it); false when the link is not open or the line could not be sent. */
bool fk_net_send(fk_net *n, const char *line);
/* Takes up to max received lines (each malloc'd, without its newline; the caller frees them); returns how many. */
int fk_net_poll(fk_net *n, char **lines, int max);
void fk_net_close(fk_net *n);
