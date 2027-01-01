# Changelog

One section per version, newest first. `datum update` and Settings > About show
the section of a new version.

## 0.1.22

- A new look. Screens are dark glass, and what is on, current or full is lit. There are no more outlines, paper colors, hatches or stripes. All corners are square.
- Light mode is cool gray instead of cream.
- The bar can be on the left (Settings > Appearance). It is quieter: an icon once, a number only while it matters.
- The desktop shows one display along the bottom: the date, the time in lit dots, the daylight, and four system values (processor, memory, disk, temperature) with their own drawings. The big workspace number is gone.
- A small picture made of dots stands on the display: a survey station on a hill, the sun by day and the moon and stars by night, at your place.
- The now playing card is simpler. The record drawing is gone.
- Pop-ups, panels, the launcher, the session menu, Overview and the lock screen follow the new look. Red now means only that something needs your attention.
- The volume and brightness pop-up sits above the desktop display, so it no longer covers the time.
- Interface sounds are softer: one small wooden bar, struck once for a tick and twice for confirm or error.
- Ghostty, Qt and KDE app colors match the new look.

## 0.1.21

- The current workspace in the bar is ink, not red. Red now only means that something needs attention.
- Settings > Appearance > Reduce motion: panels, windows and workspaces change at once.
- The temperature scale shows the limit of your CPU. The number turns red only when it stays there for 10 s, not at every short peak.
- The network and battery history show the highest value at its bar, and the battery also the lowest.

## 0.1.20

- Each screen always has nine workspaces. The Overview no longer adds or removes them.

## 0.1.19

- Overview: the keys also work while you hold Super.
- Overview: arrows also select empty workspaces, and do not stop at the end of a row.
- Overview: `-` and Enter work on an empty workspace, and `+` selects the new one.
- Overview: a mouse at rest no longer takes the selection from the keys.
- Removing a workspace: the bar shows the new numbers, and `-` works again and again.
- Overview: with nine workspaces it says that nine is the most.

## 0.1.18

- Overview: empty workspaces show as small numbers, and you can drop a window on
  them. `+` adds a workspace, and a cross or `-` removes one. Its windows join the
  workspace before it. Each screen can have 1 to 9.
- Overview: app icons and names on the windows, arrows that go the way they point,
  and Q or a middle click to close a window.
- Super+arrows also reach floating windows. Super+G switches between floating and
  tiled windows, and Alt+Tab goes to the next window.
- Super+Shift+arrows move a window.

## 0.1.17

- Click an app icon on the bar to focus that app. Drag it to another workspace
  number to send the app there.
- While music plays, the bar has a pause button. Hover shows the song.
- The player that you pause stays on the desktop and the bar. Another paused
  player took its place before.
- The Audio panel has one slider for each app, also when the app plays more than
  one sound.
- When an app changes its notification, the log shows the new text and the pop-up
  stays longer. Temporary notifications do not go in the log.
- The computer sleeps only after the lock covers every screen.

## 0.1.16

- The bar shows which apps are on each workspace: their icons are beside the
  number. They replace the short line.
- A calmer bar: network, volume and brightness are icons, and hover shows the
  value. The battery icon shows how full it is, with the number only while it
  discharges. The word DATUM beside the logo is gone, and so is the window title
  when the windows have title tabs.

## 0.1.15

- The bar shows all nine workspaces of the screen, also the empty ones. A short
  line under the number marks a workspace that has windows.
- `datum doctor` tells you when the screen share picker cannot start because its
  package does not match the installed Hyprland libraries.

## 0.1.14

- A notification sound no longer opens the volume pop-up. It opens only when the
  volume or mute really changes.

## 0.1.13

- Choose the charge limit: 60, 70, 80 or 90 percent, or off. The system asks for
  your password when you change the percentage, but not when you turn the limit on
  or off.

## 0.1.12

- Charge limit, in Settings > Power: the battery stops charging at a lower level,
  usually 80 percent, so that it lasts longer. It works on laptops where UPower
  supports it.

## 0.1.11

- A screen that you turn off stays off. It came back after 15 seconds unless you
  pressed KEEP, and that button could be on the screen that had just turned off.
- When you go from two screens to one, the workspaces merge: windows from
  workspace 2 of the lost screen join workspace 2. They go back when the screen
  returns.
- Hover tips: app names on tray icons and workspaces, what the DATUM logo, volume,
  brightness and DND do, what each screenshot option does, and the full text of
  titles and names that are cut off.
- A click on the DATUM logo opens the menu every time. It worked only once after
  login.
- Two screens that ended up in the same place are moved side by side.

## 0.1.10

- Screenshots are correct at screen scales such as 125 percent. A region showed
  the wrong part of the screen, and a whole screen lost its top.
- The icons in the bar and panels are sharp at every scale, and a little larger.

## 0.1.9

- Dropdown lists scroll with a touchpad and have a scroll bar. Settings pages
  and the page list have one too.
- Borders are even at every screen scale. At 125 percent, some sides were thicker
  than others, and round corners had gaps. All corners are now square.
- The interface size setting is gone. The scale in Settings > Displays sets the
  size of the shell and of apps.

## 0.1.8

- Text in the shell and Settings is larger, and gray text has more contrast.
  Buttons, lists and the areas you can click are larger too.
- Settings > Appearance has an interface size (90 to 150 percent), a text font
  and a label font. You can use any installed font. Log in again after this
  update before you change the size.
- Dolphin is readable again: the desktop no longer shows through the file list
  of the Darkly style, and the selected place shows its name.
- Settings fits below the bar and on small screens. The most used pages come
  first, search finds more, and long lists jump to the letters you type. A
  half-typed Wi-Fi password stays, and scrolling no longer moves sliders.
- Bar panels: a button to the network and sound settings, a mute button for each
  app, and keys for volume and brightness.
- Screenshot: "Save as" works again, UNDER POINTER asks for a click, and a delay
  shows a countdown.
- Overview: Shift + 1 to 9 sends the selected window to that workspace.
- Panels and pop-ups keep their borders and whole letters at fractional scales.
- Apps that you start from the launcher no longer get the shell's own drawing
  settings.

## 0.1.7

- Apps follow DATUM's light or dark mode while they run: Qt and KDE apps,
  Firefox-based browsers, libadwaita apps, and Ghostty with its new DATUM theme.
  Chrome follows after you restart it. Log in again after this update. Turn it
  off in Settings > Appearance. Plasma keeps its own colors.

## 0.1.6

- Overview: when a window covers others (fullscreen, floating, groups), the
  workspace spreads its windows side by side, so you see all of them. The window
  you choose now always gets the focus, and a resting pointer selects nothing.
- Dragging a window keeps it where you grabbed it. The pointer no longer jumps
  to the middle, and the grab cursor shows as soon as you press the title tab.

## 0.1.5

- Updates: when a new version needs packages, UPDATE opens a terminal that asks
  for your password and finishes the update.
- The notice about a new version has an UPDATE button.

## 0.1.4

- Screens: when only one screen is connected, it is always on, also at login and
  when you turned it off before. Your layout comes back with the other screen.

## 0.1.3

- Brightness: a monitor that did not answer at login is found again, so its
  brightness control works.

## 0.1.2

- Tray menus: submenus show their entries again.

## 0.1.1

- Click a notification in the clock panel's log to read all of it and open its app.
- The log has pages, so you can reach older entries.

## 0.1.0

First version with a number.

- Settings > About shows new versions and installs them. In a terminal: `datum update`.
- Displays: turn a screen back on, drag it to its place, keep or go back.
- One switch design for on and off, and dropdowns in the bar's display panel.
- Help page and Settings button in the session menu.
- The installer asks where to put DATUM.
