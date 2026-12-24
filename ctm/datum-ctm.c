// datum-ctm: sets a colour transform matrix (CTM) per output through
// Hyprland's hyprland_ctm_control_manager_v1. The display hardware applies
// the matrix, so it costs no GPU time, keeps direct scanout, and does not
// show in screenshots. DATUM uses it for the night filter and for software
// brightness on monitors that ignore DDC/CI writes.
//
// stdin, one command per line:
//   <output-name> m0 m1 m2 m3 m4 m5 m6 m7 m8   row-major 3x3 matrix
// Every line re-sends all known matrices and commits. Outputs that appear
// later get their matrix when they show up. On stdin EOF the program exits
// and Hyprland restores the identity matrix.
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wayland-client.h>
#include "ctm-protocol.h"

#define MAX 16
struct out { struct wl_output *o; uint32_t id; char name[64]; };
struct mat { char name[64]; double m[9]; };
static struct out outs[MAX];
static struct mat mats[MAX];
static int nmats;
static struct hyprland_ctm_control_manager_v1 *mgr;
static struct wl_display *dpy;

static void apply(void) {
  if (!mgr) return;
  int any = 0;
  for (int i = 0; i < MAX; i++) {
    if (!outs[i].o || !outs[i].name[0]) continue;
    for (int j = 0; j < nmats; j++) {
      if (strcmp(outs[i].name, mats[j].name)) continue;
      double *m = mats[j].m;
      hyprland_ctm_control_manager_v1_set_ctm_for_output(mgr, outs[i].o,
        wl_fixed_from_double(m[0]), wl_fixed_from_double(m[1]), wl_fixed_from_double(m[2]),
        wl_fixed_from_double(m[3]), wl_fixed_from_double(m[4]), wl_fixed_from_double(m[5]),
        wl_fixed_from_double(m[6]), wl_fixed_from_double(m[7]), wl_fixed_from_double(m[8]));
      any = 1;
    }
  }
  if (any) hyprland_ctm_control_manager_v1_commit(mgr);
  wl_display_flush(dpy);
}

static void o_name(void *d, struct wl_output *o, const char *name) {
  struct out *x = d; snprintf(x->name, sizeof x->name, "%s", name);
}
static void o_done(void *d, struct wl_output *o) { apply(); }
static void o_geom(void *d, struct wl_output *o, int32_t a, int32_t b, int32_t c, int32_t e, int32_t f, const char *g, const char *h, int32_t i) {}
static void o_mode(void *d, struct wl_output *o, uint32_t a, int32_t b, int32_t c, int32_t e) {}
static void o_scale(void *d, struct wl_output *o, int32_t s) {}
static void o_desc(void *d, struct wl_output *o, const char *s) {}
static const struct wl_output_listener olis = { o_geom, o_mode, o_done, o_scale, o_name, o_desc };

static void blocked(void *d, struct hyprland_ctm_control_manager_v1 *m) {
  fprintf(stderr, "datum-ctm: blocked, another CTM client is active\n");
}
static const struct hyprland_ctm_control_manager_v1_listener mlis = { blocked };

static void g_add(void *d, struct wl_registry *r, uint32_t id, const char *iface, uint32_t ver) {
  if (!strcmp(iface, hyprland_ctm_control_manager_v1_interface.name)) {
    mgr = wl_registry_bind(r, id, &hyprland_ctm_control_manager_v1_interface, ver < 2 ? ver : 2);
    hyprland_ctm_control_manager_v1_add_listener(mgr, &mlis, NULL);
  } else if (!strcmp(iface, wl_output_interface.name) && ver >= 4) {
    for (int i = 0; i < MAX; i++) if (!outs[i].o) {
      outs[i].id = id; outs[i].name[0] = 0;
      outs[i].o = wl_registry_bind(r, id, &wl_output_interface, 4);
      wl_output_add_listener(outs[i].o, &olis, &outs[i]);
      break;
    }
  }
}
static void g_rm(void *d, struct wl_registry *r, uint32_t id) {
  for (int i = 0; i < MAX; i++) if (outs[i].o && outs[i].id == id) {
    wl_output_release(outs[i].o); outs[i].o = NULL;
  }
}
static const struct wl_registry_listener rlis = { g_add, g_rm };

static void line(char *s) {
  struct mat m = {0};
  if (sscanf(s, "%63s %lf %lf %lf %lf %lf %lf %lf %lf %lf", m.name,
             &m.m[0], &m.m[1], &m.m[2], &m.m[3], &m.m[4], &m.m[5], &m.m[6], &m.m[7], &m.m[8]) != 10) {
    fprintf(stderr, "datum-ctm: bad line: %s", s); return;
  }
  int j = 0;
  while (j < nmats && strcmp(mats[j].name, m.name)) j++;
  if (j == MAX) return;
  if (j == nmats) nmats++;
  mats[j] = m;
  apply();
}

int main(void) {
  dpy = wl_display_connect(NULL);
  if (!dpy) { fprintf(stderr, "datum-ctm: no Wayland display\n"); return 1; }
  wl_registry_add_listener(wl_display_get_registry(dpy), &rlis, NULL);
  wl_display_roundtrip(dpy);
  wl_display_roundtrip(dpy);
  if (!mgr) { fprintf(stderr, "datum-ctm: compositor has no CTM control\n"); return 1; }
  setvbuf(stdin, NULL, _IOLBF, 0);
  struct pollfd p[2] = { { wl_display_get_fd(dpy), POLLIN, 0 }, { 0, POLLIN, 0 } };
  char buf[512];
  for (;;) {
    wl_display_flush(dpy);
    if (poll(p, 2, -1) < 0) break;
    if (p[0].revents & POLLIN) { if (wl_display_dispatch(dpy) < 0) break; }
    if (p[0].revents & (POLLERR | POLLHUP)) break;
    if (p[1].revents & (POLLIN | POLLHUP)) {
      if (!fgets(buf, sizeof buf, stdin)) break;
      line(buf);
    }
  }
  return 0;
}
