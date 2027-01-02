// datum-theme: apps follow DATUM's light or dark mode, in the Hyprland session
// only (docs/app-colors.md). It does two things:
//   - It is a Settings portal backend. libadwaita apps, Ghostty, browsers and
//     Electron apps ask the portal for the color scheme and change at once.
//   - It runs apply.sh when the mode changes. That gives Qt and KDE apps their
//     colors.
// Shared files (kdeglobals, dconf, GTK settings) are never written.
// Usage: datum-theme APPLY_SCRIPT
#include <errno.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/inotify.h>
#include <sys/wait.h>
#include <systemd/sd-bus.h>
#include <unistd.h>

#define PATH "/org/freedesktop/portal/desktop"
#define IFACE "org.freedesktop.impl.portal.Settings"
#define NAME "org.freedesktop.impl.portal.desktop.datum"

static const char *NS[2] = {"org.freedesktop.appearance", "org.gnome.desktop.interface"};
static char mode_dir[4096];
static const char *script;
static int dark, on;                    // on: the setting "Apps follow the mode"

static size_t slurp(const char *dir, const char *name, char *buf, size_t n) {
  char p[4200];
  snprintf(p, sizeof p, "%s/%s", dir, name);
  FILE *f = fopen(p, "r");
  size_t r = f ? fread(buf, 1, n - 1, f) : 0;
  if (f) fclose(f);
  buf[r] = 0;
  return r;
}

// look.json is written by `datumctl look emit` (the shell and the Settings
// app trigger it): {"mode": "dark", ..., "appColors": true, ...}. This tool
// never parses settings.json.
static void load(void) {
  static char buf[65536];
  slurp(mode_dir, "look.json", buf, sizeof buf);
  const char *m = strstr(buf, "\"mode\"");
  if (m) {
    m = strchr(m, ':');
    if (m) m++;
    while (m && (*m == ' ' || *m == '\n' || *m == '\t')) m++;
  }
  dark = m && !strncmp(m, "\"dark\"", 6);
  const char *k = strstr(buf, "\"appColors\"");
  if (k) k += strlen("\"appColors\"");
  while (k && (*k == ':' || *k == ' ')) k++;
  on = !(k && !strncmp(k, "false", 5));
}

static void apply(void) {
  pid_t p = fork();
  if (!p) {
    execl("/bin/sh", "sh", script, on ? (dark ? "dark" : "light") : "off", (char *)0);
    _exit(127);
  }
  if (p > 0) waitpid(p, 0, 0);
}

// The value of one namespace: color-scheme as a number, or as GNOME's word.
static int put_value(sd_bus_message *m, int ns) {
  if (ns == 0) return sd_bus_message_append(m, "v", "u", dark ? 1u : 2u);
  return sd_bus_message_append(m, "v", "s", dark ? "prefer-dark" : "prefer-light");
}

static int on_read(sd_bus_message *m, void *u, sd_bus_error *e) {
  const char *ns, *key;
  int r = sd_bus_message_read(m, "ss", &ns, &key);
  if (r < 0) return r;
  for (int i = 0; on && i < 2; i++)
    if (!strcmp(ns, NS[i]) && !strcmp(key, "color-scheme")) {
      sd_bus_message *out = 0;
      r = sd_bus_message_new_method_return(m, &out);
      if (r >= 0) r = put_value(out, i);
      if (r >= 0) r = sd_bus_send(0, out, 0);
      sd_bus_message_unref(out);
      return r < 0 ? r : 1;
    }
  // The next backend answers.
  return sd_bus_reply_method_errorf(m, "org.freedesktop.portal.Error.NotFound", "Not set by DATUM");
}

// Namespaces may end in "*". An empty list, or "", means all.
static int wanted(char **list, const char *ns) {
  if (!list || !*list) return 1;
  for (; *list; list++) {
    size_t n = strlen(*list);
    if (!n || !strcmp(*list, ns) || ((*list)[n - 1] == '*' && !strncmp(*list, ns, n - 1))) return 1;
  }
  return 0;
}

static int on_read_all(sd_bus_message *m, void *u, sd_bus_error *e) {
  char **list = 0;
  sd_bus_message *out = 0;
  int r = sd_bus_message_read_strv(m, &list);
  if (r >= 0) r = sd_bus_message_new_method_return(m, &out);
  if (r >= 0) r = sd_bus_message_open_container(out, 'a', "{sa{sv}}");
  for (int i = 0; r >= 0 && on && i < 2; i++) {
    if (!wanted(list, NS[i])) continue;
    if ((r = sd_bus_message_open_container(out, 'e', "sa{sv}")) < 0 || (r = sd_bus_message_append(out, "s", NS[i])) < 0 ||
        (r = sd_bus_message_open_container(out, 'a', "{sv}")) < 0 || (r = sd_bus_message_open_container(out, 'e', "sv")) < 0 ||
        (r = sd_bus_message_append(out, "s", "color-scheme")) < 0 || (r = put_value(out, i)) < 0) break;
    for (int c = 0; c < 3 && r >= 0; c++) r = sd_bus_message_close_container(out);
  }
  if (r >= 0) r = sd_bus_message_close_container(out);
  if (r >= 0) r = sd_bus_send(0, out, 0);
  sd_bus_message_unref(out);
  for (char **s = list; s && *s; s++) free(*s);
  free(list);
  return r < 0 ? r : 1;
}

static int on_version(sd_bus *b, const char *p, const char *i, const char *n, sd_bus_message *m, void *u, sd_bus_error *e) {
  return sd_bus_message_append(m, "u", 1u);
}

static const sd_bus_vtable table[] = {
  SD_BUS_VTABLE_START(0),
  SD_BUS_METHOD("Read", "ss", "v", on_read, SD_BUS_VTABLE_UNPRIVILEGED),
  SD_BUS_METHOD("ReadAll", "as", "a{sa{sv}}", on_read_all, SD_BUS_VTABLE_UNPRIVILEGED),
  SD_BUS_SIGNAL("SettingChanged", "ssv", 0),
  SD_BUS_PROPERTY("version", "u", on_version, 0, SD_BUS_VTABLE_PROPERTY_CONST),
  SD_BUS_VTABLE_END};

static void announce(sd_bus *bus) {
  for (int i = 0; on && i < 2; i++) {
    sd_bus_message *s = 0;
    if (sd_bus_message_new_signal(bus, &s, PATH, IFACE, "SettingChanged") >= 0 &&
        sd_bus_message_append(s, "ss", NS[i], "color-scheme") >= 0 && put_value(s, i) >= 0) sd_bus_send(bus, s, 0);
    sd_bus_message_unref(s);
  }
}

static void dir(char *out, size_t n, const char *var, const char *fallback) {
  const char *v = getenv(var), *home = getenv("HOME");
  if (v && *v) snprintf(out, n, "%s/datum", v);
  else snprintf(out, n, "%s/%s/datum", home ? home : "", fallback);
}

int main(int argc, char **argv) {
  if (argc != 2) { fprintf(stderr, "usage: datum-theme APPLY_SCRIPT\n"); return 2; }
  script = argv[1];
  dir(mode_dir, sizeof mode_dir, "XDG_STATE_HOME", ".local/state");

  sd_bus *bus = 0;
  int r = sd_bus_open_user(&bus);
  if (r >= 0) r = sd_bus_add_object_vtable(bus, 0, PATH, IFACE, table, 0);
  load();
  if (r >= 0) r = sd_bus_request_name(bus, NAME, 0);
  if (r == -EEXIST) return 0;           // already running
  if (r < 0) { fprintf(stderr, "datum-theme: %s\n", strerror(-r)); return 1; }

  // look.json is replaced, not only written, so watch its folder. It holds
  // both the mode and appColors.
  int in = inotify_init1(IN_NONBLOCK | IN_CLOEXEC);
  inotify_add_watch(in, mode_dir, IN_CLOSE_WRITE | IN_MOVED_TO);
  apply();
  announce(bus);

  for (;;) {
    while ((r = sd_bus_process(bus, 0)) > 0) {}
    if (r < 0) return 1;                // the bus is gone: the session ended
    struct pollfd p[2] = {{sd_bus_get_fd(bus), sd_bus_get_events(bus), 0}, {in, POLLIN, 0}};
    if (poll(p, 2, -1) < 0 && errno != EINTR) return 1;
    if (!(p[1].revents & POLLIN)) continue;
    char ev[4096];
    while (read(in, ev, sizeof ev) > 0) {}
    int was_dark = dark, was_on = on;
    load();
    if (dark == was_dark && on == was_on) continue;
    apply();
    announce(bus);
  }
}
