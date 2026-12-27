#!/usr/bin/env python3
"""GTK4 usage popup for the waybar ai-usage module."""

import json
import math
import os
import signal
import subprocess
import sys
import threading
import time
from pathlib import Path

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Gdk", "4.0")
from gi.repository import Gdk, Gio, GLib, Gtk  # noqa: E402

APP_ID = "org.gio.aiusage"
HOME = Path.home()
CACHE_FILE = (
    Path(os.environ.get("XDG_CACHE_HOME") or (HOME / ".cache"))
    / "ai-usage"
    / "state.json"
)
AI_USAGE = os.environ.get("AI_USAGE_BIN") or str(HOME / ".local" / "bin" / "ai-usage")
PID_FILE = Path(os.environ.get("XDG_RUNTIME_DIR") or "/tmp") / "ai-usage-panel.pid"

PROVIDERS = (
    ("claude", "✻", "Claude"),
    ("opencode", "", "OpenCode Go"),
    ("mistral", "▲", "Mistral"),
    ("antigravity", "✦", "Antigravity"),
)

CSS = """
/* base00 tint over Hyprland blur (denser than the bar so text stays readable), square corners. */
* {
  border-radius: 0px;
}
window.ai-usage-window {
  background-color: transparent;
  font-family: "OpenMono Nerd";
}
.panel {
  background-color: rgba(14, 16, 18, 0.80);
  border: 1px solid rgba(202, 204, 204, 0.14);
  padding: 10px;
}
.card {
  background-color: rgba(202, 204, 204, 0.06);
  border: 1px solid rgba(202, 204, 204, 0.08);
  padding: 12px 14px 13px 14px;
  margin-bottom: 8px;
}
.icon {
  color: #cacccc;
  font-size: 15px;
}
.provider {
  color: #d5d5d5;
  font-size: 14px;
  font-weight: bold;
}
.plan {
  color: #aeaeae;
  font-size: 12px;
}
.status-ok {
  color: #9fa5a9;
  font-size: 10px;
}
.status-warn {
  color: #ba6b40;
  font-size: 10px;
}
.row-label {
  color: #cacccc;
  font-size: 12px;
}
.reset {
  color: #aeaeae;
  font-size: 11px;
}
.percent {
  color: #d5d5d5;
  font-size: 13px;
  font-weight: bold;
}
.percent.warn {
  color: #ba6b40;
}
.detail {
  color: #aeaeae;
  font-size: 10px;
}
.error {
  color: #ba6b40;
  font-size: 10px;
}
progressbar {
  min-height: 5px;
  min-width: 0px;
}
progressbar trough {
  background-color: rgba(202, 204, 204, 0.14);
  min-height: 5px;
  border: none;
}
progressbar progress {
  background-color: #cacccc;
  min-height: 5px;
  border: none;
}
progressbar.warn progress {
  background-color: #ba6b40;
}
.footer-label {
  color: #aeaeae;
  font-size: 11px;
}
.refresh-button {
  background-color: transparent;
  border: none;
  box-shadow: none;
  padding: 0px 4px;
  min-height: 0px;
  min-width: 0px;
  color: #aeaeae;
  font-size: 16px;
}
.refresh-button:hover {
  color: #d5d5d5;
}
"""


def clamp_percent(value):
    try:
        return max(0.0, min(100.0, float(value)))
    except (TypeError, ValueError):
        return 0.0


def fmt_percent(value):
    rounded = int(math.floor(clamp_percent(value) + 0.5))
    return f"{rounded}%"


def parse_time(value):
    if not value:
        return None
    import datetime

    try:
        dt = datetime.datetime.fromisoformat(str(value).replace("Z", "+00:00"))
    except ValueError:
        return None
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=datetime.timezone.utc)
    return dt


def fmt_reset(value):
    import datetime

    dt = parse_time(value)
    if dt is None:
        return ""
    now = datetime.datetime.now(datetime.timezone.utc)
    secs = (dt - now).total_seconds()
    if secs <= 0:
        return "now"
    if secs < 3600:
        return f"{max(1, int(secs // 60))}m"
    if secs < 86400:
        hours = int(secs // 3600)
        minutes = int((secs % 3600) // 60)
        return f"{hours}h {minutes}m" if minutes else f"{hours}h"
    return dt.astimezone().strftime("%a %H:%M")


def fmt_age(seconds):
    seconds = max(0, int(seconds))
    if seconds < 10:
        return "just now"
    if seconds < 60:
        return f"{seconds}s ago"
    if seconds < 3600:
        return f"{seconds // 60}m ago"
    return f"{seconds // 3600}h ago"


def load_state():
    try:
        with open(CACHE_FILE, encoding="utf-8") as handle:
            data = json.load(handle)
        if isinstance(data, dict) and isinstance(data.get("providers"), dict):
            return data
    except (OSError, json.JSONDecodeError):
        pass
    return {"updated": 0, "providers": {}}


def pid_alive(pid):
    """True only if pid is a running ai-usage panel (guards against PID reuse)."""
    try:
        with open(f"/proc/{pid}/cmdline", "rb") as handle:
            return b"panel.py" in handle.read()
    except OSError:
        return False


def read_pidfile():
    try:
        return int(PID_FILE.read_text().strip())
    except Exception:
        return None


def toggle():
    pid = read_pidfile()
    if pid and pid != os.getpid() and pid_alive(pid):
        try:
            os.kill(pid, signal.SIGTERM)
        except OSError:
            pass
        raise SystemExit(0)
    env = os.environ.copy()
    env.pop("AI_USAGE_TOGGLE_CHILD", None)
    subprocess.Popen(
        [sys.executable, os.path.abspath(__file__)],
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
        env=env,
    )
    raise SystemExit(0)


class UsageWindow(Gtk.ApplicationWindow):
    def __init__(self, app):
        super().__init__(application=app)
        self.set_title("AI Usage")
        self.set_decorated(False)
        self.set_default_size(380, -1)
        self.set_resizable(False)
        self.add_css_class("ai-usage-window")
        self.cache = load_state()
        self.refreshing = False
        self.closed = False

        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        root.add_css_class("panel")
        self.set_child(root)

        self.cards_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        root.append(self.cards_box)

        footer = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=6)
        self.age_label = Gtk.Label(label="")
        self.age_label.add_css_class("footer-label")
        self.age_label.set_halign(Gtk.Align.START)
        self.age_label.set_hexpand(True)
        footer.append(self.age_label)
        self.refresh_button = Gtk.Button(label="↻")
        self.refresh_button.add_css_class("refresh-button")
        self.refresh_button.set_tooltip_text("Refresh")
        self.refresh_button.connect("clicked", lambda *_: self.refresh())
        footer.append(self.refresh_button)
        root.append(footer)

        key = Gtk.EventControllerKey()
        key.connect("key-pressed", self.on_key_pressed)
        self.add_controller(key)
        # No close-on-focus-loss: Hyprland's follow_mouse hands focus to whatever
        # is under the cursor, so moving the mouse off (e.g. to take a screenshot)
        # would close it. Close with the bar icon (toggle) or Esc.
        self.connect("close-request", self.on_close)

        self.render()
        self.update_age_label()
        GLib.timeout_add(1000, self.tick)
        GLib.timeout_add(60000, self.auto_refresh)
        self.refresh()

    # ------------------------------------------------------------- events
    def on_key_pressed(self, _controller, keyval, _keycode, _state):
        if keyval == Gdk.KEY_Escape:
            self.close()
            return True
        return False

    def on_close(self, *_args):
        self.closed = True
        pid = read_pidfile()
        if pid == os.getpid():
            try:
                PID_FILE.unlink()
            except OSError:
                pass
        return False

    def tick(self):
        if self.closed:
            return False
        self.update_age_label()
        return True

    def auto_refresh(self):
        if self.closed:
            return False
        if not self.refreshing:
            self.refresh()
        return True

    # ------------------------------------------------------------ refresh
    def refresh(self):
        if self.refreshing:
            return
        self.refreshing = True
        threading.Thread(target=self._refresh_worker, daemon=True).start()

    def _refresh_worker(self):
        try:
            subprocess.run(
                [AI_USAGE, "refresh"],
                stdin=subprocess.DEVNULL,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=35,
            )
        except Exception:
            pass
        GLib.idle_add(self._refresh_done)

    def _refresh_done(self):
        self.refreshing = False
        if self.closed:
            return False
        self.cache = load_state()
        self.render()
        self.update_age_label()
        return False

    def update_age_label(self):
        updated = self.cache.get("updated") or 0
        if updated:
            self.age_label.set_label(f"updated {fmt_age(time.time() - updated)}")
        else:
            self.age_label.set_label("not updated yet")

    # ------------------------------------------------------------- render
    def render(self):
        while True:
            child = self.cards_box.get_first_child()
            if child is None:
                break
            self.cards_box.remove(child)
        providers = self.cache.get("providers") or {}
        for key, icon, title in PROVIDERS:
            provider = providers.get(key) or {}
            self.cards_box.append(self.make_card(icon, title, provider))
        self.queue_resize()

    def make_card(self, icon, title, provider):
        card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=9)
        card.add_css_class("card")

        header = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=6)
        icon_label = Gtk.Label(label=icon)
        icon_label.add_css_class("icon")
        header.append(icon_label)
        name = Gtk.Label(label=str(provider.get("name") or title))
        name.add_css_class("provider")
        header.append(name)
        plan = str(provider.get("plan") or "")
        if plan:
            plan_label = Gtk.Label(label=plan)
            plan_label.add_css_class("plan")
            header.append(plan_label)
        spacer = Gtk.Box()
        spacer.set_hexpand(True)
        header.append(spacer)

        windows = provider.get("windows") or []
        pcts = [clamp_percent(w.get("percent")) for w in windows]
        warning = bool(provider.get("error")) or any(pct >= 80 for pct in pcts)
        dot = Gtk.Label(label="●")
        dot.add_css_class("status-warn" if warning else "status-ok")
        header.append(dot)
        card.append(header)

        for window in windows:
            pct = clamp_percent(window.get("percent"))
            row = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
            top = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
            label = Gtk.Label(label=str(window.get("label") or ""))
            label.add_css_class("row-label")
            label.set_xalign(0)
            label.set_hexpand(True)
            top.append(label)
            reset = Gtk.Label(label=fmt_reset(window.get("reset")))
            reset.add_css_class("reset")
            reset.set_xalign(1)
            top.append(reset)
            pct_label = Gtk.Label(label=fmt_percent(pct))
            pct_label.add_css_class("percent")
            if pct >= 80:
                pct_label.add_css_class("warn")
            pct_label.set_xalign(1)
            pct_label.set_size_request(40, -1)
            top.append(pct_label)
            row.append(top)
            bar = Gtk.ProgressBar()
            bar.set_show_text(False)
            bar.set_fraction(max(0.0, min(1.0, pct / 100.0)))
            if pct >= 80:
                bar.add_css_class("warn")
            row.append(bar)
            detail = window.get("detail")
            if detail:
                detail_label = Gtk.Label(label=str(detail))
                detail_label.add_css_class("detail")
                detail_label.set_xalign(0)
                row.append(detail_label)
            card.append(row)

        if provider.get("error"):
            error_label = Gtk.Label(label=str(provider["error"]))
            error_label.add_css_class("error")
            error_label.set_xalign(0)
            error_label.set_wrap(True)
            error_label.set_max_width_chars(46)
            card.append(error_label)
        elif not windows:
            empty = Gtk.Label(label="unavailable")
            empty.add_css_class("error")
            empty.set_xalign(0)
            card.append(empty)

        return card


class UsageApplication(Gtk.Application):
    def __init__(self):
        super().__init__(application_id=APP_ID, flags=Gio.ApplicationFlags.NON_UNIQUE)
        self.win = None
        self.connect("activate", self.on_activate)

    def on_activate(self, _app):
        if self.win is None:
            self.win = UsageWindow(self)
        self.win.present()


def main():
    if "--toggle" in sys.argv[1:]:
        toggle()

    if "--headless-check" in sys.argv[1:]:
        print("panel ok")
        return

    try:
        PID_FILE.write_text(str(os.getpid()))
    except OSError:
        pass
    try:
        display = Gdk.Display.get_default()
        if display is None:
            raise SystemExit("no display")
        provider = Gtk.CssProvider()
        provider.load_from_string(CSS)
        Gtk.StyleContext.add_provider_for_display(
            display, provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
        )
        app = UsageApplication()
        app.run([])
    finally:
        if read_pidfile() == os.getpid():
            try:
                PID_FILE.unlink()
            except OSError:
                pass


if __name__ == "__main__":
    main()
