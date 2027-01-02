// Window of Réglages (fili-settings): the settings of Filigrane, like the System Preferences of Mac OS X. The first view is
// a grid of panes by category; a pane replaces it, Back / Forward and Show All move between them, the search dims the
// panes that do not match. The window keeps no setting: each pane reads and changes a setting through the command that
// owns it (src/commands.rs), and a change applies at once. The anatomy is the one of every fili-* window (app-window.md
// of the filigrane-ui skill). Shortcuts: Ctrl+L show all, Ctrl+[ back, Ctrl+] forward, Ctrl+F search, Ctrl+R read again,
// Ctrl+W close.
import QtQuick
import QtQuick.Controls.Basic
import Fili.Settings
import Fili.UI

ApplicationWindow {
    id: win
    // The kit reads the theme through the application's object. Evaluated first: the tokens must be right from the first binding
    readonly property bool kitReady: { FiliHost.backend = Fili; return true; }
    FontLoader { source: "qrc:/qt/qml/Fili/Settings/fonts/Jost-Variable.ttf" }
    FontLoader { source: "qrc:/qt/qml/Fili/Settings/fonts/JetBrainsMono-Variable.ttf" }
    FontLoader { source: "qrc:/qt/qml/Fili/Settings/fonts/FiliIcons.ttf" }
    width: 720
    height: 640
    minimumWidth: 520
    minimumHeight: 400
    visible: true
    color: FiliTheme.background
    title: current ? current.label : "Réglages"

    Panes { id: panes }

    // ---- The panes --------------------------------------------------------------------------------------------------
    // One entry per pane (src/panes/ has the commands of each): id, name, FiliIcon, category, QML file (qml/<file>.qml),
    // search keywords, and the name of each of its changes in the footer ("Theme changed")
    readonly property var categories: [
        { id: "personal", label: Fili.tr("Personal") },
        { id: "hardware", label: Fili.tr("Hardware") },
        { id: "network", label: Fili.tr("Network") },
        { id: "system", label: Fili.tr("System") },
        { id: "applications", label: Fili.tr("Applications") }
    ]
    // The panes declared by applications (shell/settings/<id>.toml, src/manifests.rs), drawn by ManifestPane.qml. One named
    // like a pane of the window takes its place.
    readonly property var declared: JSON.parse(Fili.manifests())
    readonly property var paneList: builtinPanes.filter(p => !declared.some(d => d.id === p.id)).concat(declared.map(d => ({
        id: d.id, label: d.label, icon: d.icon, category: d.category, file: "ManifestPane", keywords: d.keywords, manifest: d,
        changes: d.rows.filter(r => r.kind !== "note").reduce((all, r) => Object.assign(all, { ["set:" + d.id + "." + r.id]: r.label || d.label }), {})
    })))
    readonly property var builtinPanes: [
        // Personal
        { id: "appearance", label: Fili.tr("Appearance"), icon: "palette", category: "personal", file: "AppearancePane",
          keywords: Fili.tr("theme dark light accent colour toolbar status bar window"),
          changes: { "set-theme": Fili.tr("Theme"), "set-mode": Fili.tr("Appearance"), "set-accent": Fili.tr("Accent colour"), "set-window-part": Fili.tr("Windows"), "set-font": Fili.tr("System font"), "set-app-icons": Fili.tr("Application icons"), "set-theme-reset": Fili.tr("Theme") } },
        { id: "language", label: Fili.tr("Language"), icon: "globe", category: "personal", file: "LanguagePane",
          keywords: Fili.tr("language translation locale"),
          changes: { "set-language": Fili.tr("Language") } },
        { id: "region", label: Fili.tr("Region"), icon: "compass", category: "personal", file: "RegionPane",
          keywords: Fili.tr("region format date time zone clock calendar country"),
          changes: { "set-format": Fili.tr("Formats"), "set-timezone": Fili.tr("Time zone"), "set-auto-timezone": Fili.tr("Time zone"), "set-network-time": Fili.tr("Network time"), "set-date-time": Fili.tr("Date and time") } },
        { id: "wallpaper", label: Fili.tr("Wallpaper"), icon: "image", category: "personal", file: "WallpaperPane",
          keywords: Fili.tr("wallpaper background desktop picture image"),
          changes: { "set-wallpaper": Fili.tr("Wallpaper") } },
        { id: "notifications", label: Fili.tr("Notifications"), icon: "bell", category: "personal", file: "NotificationsPane",
          keywords: Fili.tr("notifications alerts do not disturb sound banner"),
          changes: { "set-dnd": Fili.tr("Do not disturb"), "set-notify-fullscreen": Fili.tr("Notifications"), "set-notify-sound": Fili.tr("Sounds"), "set-plug-sound": Fili.tr("Sounds"), "set-default-sound": Fili.tr("Sounds"), "set-app-notify": Fili.tr("Notifications"), "set-app-sound": Fili.tr("Sounds") } },
        { id: "defaults", label: Fili.tr("Default Apps"), icon: "link", category: "personal", file: "DefaultsPane",
          keywords: Fili.tr("default applications browser mail open with edit with"),
          changes: { "set-default-app": Fili.tr("Default application"), "set-editor-add": Fili.tr("Editors"), "set-editor-remove": Fili.tr("Editors"), "set-default-command": Fili.tr("Default application"), "set-editor-command": Fili.tr("Editors") } },
        { id: "assistant", label: Fili.tr("Assistant"), icon: "sparkles", category: "personal", file: "AssistantPane",
          keywords: Fili.tr("assistant agent model claude codex opencode ai"),
          changes: { "set-assistant-agent": Fili.tr("Agent"), "set-assistant-model": Fili.tr("Model"), "set-assistant-quick-model": Fili.tr("Model"), "set-assistant-options": Fili.tr("Options") } },
        // Hardware
        { id: "energy", label: Fili.tr("Energy"), icon: "battery", category: "hardware", file: "EnergyPane",
          keywords: Fili.tr("power battery mode lock screen sleep idle"),
          changes: { "set-power-mode": Fili.tr("Power mode"), "set-idle": Fili.tr("Delays") } },
        { id: "sound", label: Fili.tr("Sound"), icon: "speaker", category: "hardware", file: "SoundPane",
          keywords: Fili.tr("sound audio volume speakers headphones microphone mute output input"),
          changes: { "set-sound-output": Fili.tr("Output"), "set-sound-input": Fili.tr("Input"), "set-volume": Fili.tr("Volume"), "set-mute": Fili.tr("Sound") } },
        { id: "bluetooth", label: Fili.tr("Bluetooth"), icon: "bluetooth", category: "hardware", file: "BluetoothPane",
          keywords: Fili.tr("bluetooth headphones mouse device pair connect"),
          changes: { "set-bluetooth": Fili.tr("Bluetooth"), "set-bluetooth-device": Fili.tr("Device") } },
        { id: "keyboard", label: Fili.tr("Keyboard"), icon: "keyboard", category: "hardware", file: "KeyboardPane",
          keywords: Fili.tr("keyboard layout variant language input bepo azerty qwerty"),
          changes: { "set-keyboard": Fili.tr("Keyboard layout"), "set-keyboard-backlight": Fili.tr("Keyboard backlight") } },
        { id: "displays", label: Fili.tr("Displays"), icon: "monitor", category: "hardware", file: "DisplaysPane",
          keywords: Fili.tr("display screen monitor scale resolution refresh rotation arrange position size brightness night light warm profile identify"),
          changes: { "set-display-layout": Fili.tr("Layout"), "set-display-mode": Fili.tr("Resolution"), "set-display-scale": Fili.tr("Scale"),
                     "set-display-rotation": Fili.tr("Rotation"), "set-display-power": Fili.tr("Displays"), "set-display-vrr": Fili.tr("Variable refresh rate"),
                     "set-display": Fili.tr("Displays"), "set-brightness": Fili.tr("Brightness"), "set-night-light": Fili.tr("Night light") } },
        // Network
        { id: "network", label: Fili.tr("Wi-Fi"), icon: "wifi", category: "network", file: "NetworkPane",
          keywords: Fili.tr("network wifi wireless internet connection password"),
          changes: { "set-wifi": Fili.tr("Wi-Fi") } },
        { id: "firewall", label: Fili.tr("Firewall"), icon: "shield", category: "network", file: "FirewallPane",
          keywords: Fili.tr("firewall douane security programs internet block"),
          changes: { "set-firewall": Fili.tr("Firewall"), "set-firewall-mode": Fili.tr("Firewall mode") } },
        // System
        { id: "updates", label: Fili.tr("Updates"), icon: "download", category: "system", file: "UpdatesPane",
          keywords: Fili.tr("update channel stable test automatic"),
          changes: { "set-update-channel": Fili.tr("Update channel"), "set-auto-update": Fili.tr("Automatic updates"), "set-auto-update-option": Fili.tr("Automatic updates") } },
        { id: "lock", label: Fili.tr("Lock Screen"), icon: "lock", category: "system", file: "LockPane",
          keywords: Fili.tr("lock screen password sign pattern fingerprint unlock"),
          changes: { "set-unlock-sign": Fili.tr("Sign"), "set-unlock-fingerprint": Fili.tr("Fingerprint"), "set-sign-clear": Fili.tr("Sign") } },
        { id: "login", label: Fili.tr("Login Items"), icon: "play", category: "system", file: "LoginPane",
          keywords: Fili.tr("login items startup autostart programs"),
          changes: { "set-login-add": Fili.tr("Login items"), "set-login-edit": Fili.tr("Login items"), "set-login-remove": Fili.tr("Login items"), "set-login-item": Fili.tr("Login items") } },
        { id: "workspaces", label: Fili.tr("Workspaces"), icon: "columns", category: "system", file: "WorkspacesPane",
          keywords: Fili.tr("workspaces displays monitors applications numbered layout"),
          changes: { "set-numbering": Fili.tr("Numbered workspaces"), "set-app-target": Fili.tr("Applications"), "set-app-layout": Fili.tr("Applications"), "set-app-forget": Fili.tr("Applications") } },
        { id: "sync", label: Fili.tr("Storage & Sync"), icon: "hard-drive", category: "system", file: "SyncPane", later: true,
          keywords: Fili.tr("cloud sync storage backup"), changes: {} },
        { id: "about", label: Fili.tr("About This Computer"), icon: "info", category: "system", file: "AboutPane",
          keywords: Fili.tr("about computer hardware processor memory disk version serial"), changes: {} }
    ]
    // What each change is called in the footer once it is done
    readonly property var changeNames: paneList.reduce((all, p) => Object.assign(all, p.changes), {})

    // ---- State ------------------------------------------------------------------------------------------------------
    // The open pane, "" for the grid; the panes before and after it
    property string pane: ""
    property var backStack: []
    property var forwardStack: []
    readonly property var current: paneList.find(p => p.id === pane) || null
    readonly property var values: panes.values !== "" ? JSON.parse(panes.values) : ({})
    // A change runs or waits for its turn
    readonly property bool changing: panes.busy || waiting.length > 0
    // The controls are disabled and the footer says so: only once a change lasts, or a short one would make them all blink.
    // Never for a level or the mute, which ask nothing and are often changed again at once.
    property bool busy: false
    // The changes chosen while another one runs and the controls still answer, in order: [setting, value]
    property var waiting: []
    property string runningSetting: ""
    readonly property var levels: ["set-brightness", "set-keyboard-backlight", "set-volume", "set-mute"]
    // A change that could not start (a bad value from ctl): shown in the footer like a failure
    property string refusal: ""
    property bool showHeader: Fili.header()
    property bool showFooter: Fili.footer()
    property bool windowButtons: Fili.windowButtons()
    property bool attentionOn: Fili.attention()
    property string attentionText: ""
    readonly property bool attending: attentionOn && attentionText !== ""
    readonly property color onAccent: (0.299 * FiliTheme.accentColor.r + 0.587 * FiliTheme.accentColor.g + 0.114 * FiliTheme.accentColor.b) > 0.55 ? "#14181f" : "#ffffff"
    readonly property color tintHover: FiliTheme.alpha(onAccent, 0.2)
    readonly property string problem: refusal !== "" ? refusal : panes.problem
    readonly property bool footerShown: showFooter || busy || problem !== "" || attending

    // The tooltip of the window, for the panes: hint(item, text) on hover, hint(item, "") when the pointer leaves
    function hint(item, text) { if (text) tooltip.show(item, { text: text }); else tooltip.hide(item); }
    function valuesOf(id) { return values[id] !== undefined ? values[id] : null; }
    // The commands a pane needed that are not installed ({programs, blocking}), null when none is missing
    function missingOf(id) { return values._missing && values._missing[id] ? values._missing[id] : null; }
    readonly property var missing: pane !== "" ? missingOf(pane) : null
    readonly property bool blocked: missing !== null && missing.blocking
    // The user's own folders (themes, sounds, wallpapers) and the theme file, created when missing; a text is why not
    function openFolder(kind) {
        const why = Fili.openFolder(kind);
        refusal = why;
        return why;
    }
    // A change that cannot be taken back asks first: confirmAsk(title, text, button, setting, value)
    function confirmAsk(title, text, button, setting, value) {
        confirm.title = title;
        confirm.text = text;
        confirm.confirmLabel = button;
        confirm.setting = setting;
        confirm.value = value;
        confirm.open();
    }
    function askResetTheme() {
        confirmAsk(Fili.tr("Remove your changes to the theme?"),
                   Fili.tr("The colours and fonts you changed in theme.toml go back to those of the theme. The theme itself stays."),
                   Fili.tr("Remove Changes"), "set-theme-reset", "tweaks");
    }
    // What a declared pane does not show: the application's own settings (`open` of its manifest)
    function openManifest(id) {
        refusal = Fili.openManifest(id);
        return refusal;
    }
    function set(setting, value) {
        if (changing) {
            // The last value chosen for a setting is the one that counts
            waiting = waiting.filter(w => w[0] !== setting || (setting === "set-volume" && w[1].split(" ")[0] !== value.split(" ")[0])).concat([[setting, value]]);
            return "";
        }
        return start(setting, value);
    }
    function start(setting, value) {
        runningSetting = setting;
        const why = panes.change(setting, value);
        refusal = why;
        return why;
    }
    function startNext() {
        if (panes.busy || waiting.length === 0)
            return;
        // Taken off the list once it runs: `changing` stays true in between
        const next = waiting[0];
        const why = start(next[0], next[1]);
        waiting = waiting.slice(1);
        if (why !== "")
            Qt.callLater(startNext);
    }
    onChangingChanged: if (!changing) busy = false
    Timer {
        interval: 300
        running: win.changing && win.levels.indexOf(win.runningSetting) < 0
        onTriggered: win.busy = true
    }
    function show(id, remember) {
        if (id === pane)
            return;
        if (remember !== false) {
            backStack = backStack.concat([pane]);
            forwardStack = [];
        }
        pane = id;
        refusal = "";
        if (id !== "")
            panes.load(id);
    }
    function back() {
        if (backStack.length === 0)
            return;
        forwardStack = forwardStack.concat([pane]);
        const to = backStack[backStack.length - 1];
        backStack = backStack.slice(0, -1);
        show(to, false);
    }
    function forward() {
        if (forwardStack.length === 0)
            return;
        backStack = backStack.concat([pane]);
        const to = forwardStack[forwardStack.length - 1];
        forwardStack = forwardStack.slice(0, -1);
        show(to, false);
    }
    function search(text) {
        show("");
        searchField.text = text;
        searchField.forceActiveFocus();
    }
    function openFirstMatch() { const id = home.first(); if (id !== "") show(id); }
    function quit() { Qt.quit(); }
    function attend(text) { attentionText = text || Fili.tr("Needs your attention"); alert(0); }
    function statusText() {
        if (attending)
            return attentionText;
        if (busy)
            return Fili.tr("Applying… the system may ask for a password");
        if (problem !== "")
            return problem;
        if (panes.done.startsWith("set-lock-setup"))
            return Fili.tr("The lock screen setup of the shell is open.");
        if (panes.done !== "") {
            const name = changeNames[panes.done.split(" ")[0]];
            return Fili.tr("%1 changed").replace("%1", name || panes.done);
        }
        return pane === "" ? Fili.tr("Each setting is kept by the part of the system it belongs to.") : "";
    }
    function publishContext() {
        panes.publishContext(JSON.stringify({ pane: pane === "" ? "home" : pane, search: searchField.text, values: pane !== "" ? valuesOf(pane) : null, busy: changing, problem: problem }));
    }

    onPaneChanged: Qt.callLater(publishContext)
    onValuesChanged: Qt.callLater(publishContext)
    onActiveChanged: {
        if (!active)
            return;
        attentionText = "";
        // A sign drawn or a finger added in the lock screen setup of the shell: read the pane again on coming back
        if (pane === "lock" && !changing)
            panes.load("lock");
    }
    Component.onCompleted: {
        const start = Fili.startPane();
        if (start !== "")
            show(start, false);
        Qt.callLater(publishContext);
    }
    Connections {
        target: panes
        // A failure while the user looks elsewhere (a password window was refused)
        function onChanged() {
            if (panes.problem !== "" && !win.active)
                win.attend(panes.problem);
            Qt.callLater(win.startNext);
        }
    }
    // `fili-settings --shot FILE [MILLISECONDS]`: draws the window into a PNG and quits (documentation, tests without a screen)
    Timer {
        readonly property var args: Qt.application.arguments
        readonly property int at: args.indexOf("--shot")
        interval: at >= 0 && at + 2 < args.length && Number(args[at + 2]) > 0 ? Number(args[at + 2]) : 2500
        running: at >= 0 && at + 1 < args.length
        onTriggered: scene.grabToImage(r => { r.saveToFile(args[at + 1]); Qt.exit(0); })
    }
    Connections {
        target: Fili
        function onThemeChanged() {
            win.showHeader = Fili.header();
            win.showFooter = Fili.footer();
            win.attentionOn = Fili.attention();
            // Changed from elsewhere too (the bar, a terminal): the pane follows
            if (win.pane === "appearance")
                panes.load("appearance");
        }
    }

    // ---- Commands: the menu of the fili-bar and the assistant (fili-settings ctl) --------------------------------------
    // `run` gets the argument (the rest of the line after the name); a text it returns is a refusal
    readonly property var actions: ({
        "home": { on: () => true, run: a => win.show("") },
        "show-pane": { on: () => true, run: a => win.paneList.some(p => p.id === a) ? win.show(a) : a === "power" ? win.show("energy") : a === "display" ? win.show("displays") : "unknown pane: " + a },
        "search": { on: () => true, run: a => win.search(a) },
        "back": { on: () => win.backStack.length > 0, run: a => win.back() },
        "forward": { on: () => win.forwardStack.length > 0, run: a => win.forward() },
        "refresh": { on: () => win.pane !== "", run: a => panes.load(win.pane) },
        "set-theme": { on: () => !win.changing, run: a => win.set("set-theme", a) },
        "set-mode": { on: () => !win.changing, run: a => win.set("set-mode", a) },
        "set-accent": { on: () => !win.changing, run: a => win.set("set-accent", a) },
        "set-window-part": { on: () => !win.changing, run: a => win.set("set-window-part", a) },
        "set-font": { on: () => !win.changing, run: a => win.set("set-font", a) },
        "set-app-icons": { on: () => !win.changing, run: a => win.set("set-app-icons", a) },
        "set-brightness": { on: () => !win.changing, run: a => win.set("set-brightness", a) },
        "set-night-light": { on: () => !win.changing, run: a => win.set("set-night-light", a) },
        "set-keyboard-backlight": { on: () => !win.changing, run: a => win.set("set-keyboard-backlight", a) },
        "set-language": { on: () => !win.changing, run: a => win.set("set-language", a) },
        "set-power-mode": { on: () => !win.changing, run: a => win.set("set-power-mode", a) },
        "set-idle": { on: () => !win.changing, run: a => win.set("set-idle", a) },
        "set-update-channel": { on: () => !win.changing, run: a => win.set("set-update-channel", a) },
        "set-auto-update": { on: () => !win.changing, run: a => win.set("set-auto-update", a) },
        "set-auto-update-option": { on: () => !win.changing, run: a => win.set("set-auto-update-option", a) },
        "set-format": { on: () => !win.changing, run: a => win.set("set-format", a) },
        "set-timezone": { on: () => !win.changing, run: a => win.set("set-timezone", a) },
        "set-auto-timezone": { on: () => !win.changing, run: a => win.set("set-auto-timezone", a) },
        "set-network-time": { on: () => !win.changing, run: a => win.set("set-network-time", a) },
        "set-date-time": { on: () => !win.changing, run: a => win.set("set-date-time", a) },
        "set-wallpaper": { on: () => !win.changing, run: a => win.set("set-wallpaper", a) },
        "set-dnd": { on: () => !win.changing, run: a => win.set("set-dnd", a) },
        "set-notify-fullscreen": { on: () => !win.changing, run: a => win.set("set-notify-fullscreen", a) },
        "set-notify-sound": { on: () => !win.changing, run: a => win.set("set-notify-sound", a) },
        "set-plug-sound": { on: () => !win.changing, run: a => win.set("set-plug-sound", a) },
        "set-default-sound": { on: () => !win.changing, run: a => win.set("set-default-sound", a) },
        "set-app-notify": { on: () => !win.changing, run: a => win.set("set-app-notify", a) },
        "set-app-sound": { on: () => !win.changing, run: a => win.set("set-app-sound", a) },
        "set-default-app": { on: () => !win.changing, run: a => win.set("set-default-app", a) },
        "set-editor-add": { on: () => !win.changing, run: a => win.set("set-editor-add", a) },
        "set-editor-remove": { on: () => !win.changing, run: a => win.set("set-editor-remove", a) },
        "set-assistant-agent": { on: () => !win.changing, run: a => win.set("set-assistant-agent", a) },
        "set-assistant-model": { on: () => !win.changing, run: a => win.set("set-assistant-model", a) },
        "set-assistant-quick-model": { on: () => !win.changing, run: a => win.set("set-assistant-quick-model", a) },
        "set-assistant-options": { on: () => !win.changing, run: a => win.set("set-assistant-options", a) },
        "set-unlock-sign": { on: () => !win.changing, run: a => win.set("set-unlock-sign", a) },
        "set-unlock-fingerprint": { on: () => !win.changing, run: a => win.set("set-unlock-fingerprint", a) },
        "set-sign-clear": { on: () => !win.changing, run: a => win.set("set-sign-clear", a) },
        "set-lock-setup": { on: () => !win.changing, run: a => win.set("set-lock-setup", a) },
        "set-login-add": { on: () => !win.changing, run: a => win.set("set-login-add", a) },
        "set-login-edit": { on: () => !win.changing, run: a => win.set("set-login-edit", a) },
        "set-login-remove": { on: () => !win.changing, run: a => win.set("set-login-remove", a) },
        "set-login-item": { on: () => !win.changing, run: a => win.set("set-login-item", a) },
        "set-numbering": { on: () => !win.changing, run: a => win.set("set-numbering", a) },
        "set-app-target": { on: () => !win.changing, run: a => win.set("set-app-target", a) },
        "set-app-layout": { on: () => !win.changing, run: a => win.set("set-app-layout", a) },
        "set-app-forget": { on: () => !win.changing, run: a => win.set("set-app-forget", a) },
        "set-sound-output": { on: () => !win.changing, run: a => win.set("set-sound-output", a) },
        "set-sound-input": { on: () => !win.changing, run: a => win.set("set-sound-input", a) },
        "set-volume": { on: () => !win.changing, run: a => win.set("set-volume", a) },
        "set-mute": { on: () => !win.changing, run: a => win.set("set-mute", a) },
        "set-bluetooth": { on: () => !win.changing, run: a => win.set("set-bluetooth", a) },
        "set-bluetooth-device": { on: () => !win.changing, run: a => win.set("set-bluetooth-device", a) },
        "set-keyboard": { on: () => !win.changing, run: a => win.set("set-keyboard", a) },
        "set-display-scale": { on: () => !win.changing, run: a => win.set("set-display-scale", a) },
        "set-display-layout": { on: () => !win.changing, run: a => win.set("set-display-layout", a) },
        "set-display-mode": { on: () => !win.changing, run: a => win.set("set-display-mode", a) },
        "set-display-rotation": { on: () => !win.changing, run: a => win.set("set-display-rotation", a) },
        "set-display-power": { on: () => !win.changing, run: a => win.set("set-display-power", a) },
        "set-display-vrr": { on: () => !win.changing, run: a => win.set("set-display-vrr", a) },
        "set-display": { on: () => !win.changing, run: a => win.set("set-display", a) },
        "set-wifi": { on: () => !win.changing, run: a => win.set("set-wifi", a) },
        "set-firewall": { on: () => !win.changing, run: a => win.set("set-firewall", a) },
        "set-firewall-mode": { on: () => !win.changing, run: a => win.set("set-firewall-mode", a) },
        "set-theme-reset": { on: () => !win.changing, run: a => win.set("set-theme-reset", a) },
        "set-default-command": { on: () => !win.changing, run: a => win.set("set-default-command", a) },
        "set-editor-command": { on: () => !win.changing, run: a => win.set("set-editor-command", a) },
        "open-folder": { on: () => true, run: a => win.openFolder(a) },
        "reset-theme": { on: () => !win.changing, run: a => win.askResetTheme() },
        "about": { on: () => true, run: a => about.show() },
        "toggle-header": { on: () => true, run: a => win.showHeader = !win.showHeader },
        "toggle-footer": { on: () => true, run: a => win.showFooter = !win.showFooter },
        "attention": { on: () => true, run: a => win.attend(a) },
        "attention-clear": { on: () => win.attentionText !== "", run: a => win.attentionText = "" },
        "debug": { on: () => true, run: a => debug.open = !debug.open },
        "toggle-window-buttons": { on: () => true, run: a => { win.windowButtons = !win.windowButtons; Fili.setWindowButtons(win.windowButtons); } },
        "window-actions": { on: () => win.windowButtons, run: a => windowPanel.visible ? windowPanel.close() : windowPanel.open() },
        "close": { on: () => true, run: a => win.quit() }
    })
    function runAction(line) {
        const text = (line || "").trim();
        const space = text.indexOf(" ");
        const name = space < 0 ? text : text.slice(0, space);
        const arg = space < 0 ? "" : text.slice(space + 1).trim();
        // set:<pane>.<row> VALUE: a row of a declared pane (an action_pattern of the catalog)
        if (name.startsWith("set:")) {
            if (changing)
                return { ok: false, error: "action disabled now: " + name };
            const why = set(name, arg);
            return why !== "" ? { ok: false, error: why } : { ok: true };
        }
        const a = actions[name];
        if (!a)
            return { ok: false, error: "unknown action: " + name + " (fili-settings ctl actions lists them)" };
        if (!a.on())
            return { ok: false, error: "action disabled now: " + name };
        const refused = a.run(arg);
        return typeof refused === "string" && refused !== "" ? { ok: false, error: refused } : { ok: true };
    }
    Connections {
        target: Fili
        function onCommand(id, verb, arg) {
            let answer;
            if (verb === "action")
                answer = win.runAction(arg);
            else if (verb === "actions")
                answer = { ok: true, actions: Object.keys(win.actions).map(n => ({ name: n, enabled: win.actions[n].on() })) };
            else if (verb === "state")
                answer = { ok: true, pane: win.pane === "" ? "home" : win.pane, search: searchField.text, values: win.pane !== "" ? win.valuesOf(win.pane) : null, busy: win.changing, problem: win.problem, done: panes.done };
            else
                answer = { ok: false, error: "unknown command: " + verb };
            Fili.reply(id, JSON.stringify(answer));
        }
    }

    // ---- Shortcuts ----------------------------------------------------------------------------------------------------
    Shortcut { sequence: "Ctrl+W"; onActivated: win.quit() }
    Shortcut { sequence: "Ctrl+Q"; onActivated: win.quit() }
    Shortcut { sequence: "Ctrl+L"; onActivated: win.runAction("home") }
    Shortcut { sequence: "Ctrl+["; onActivated: win.runAction("back") }
    Shortcut { sequence: "Ctrl+]"; onActivated: win.runAction("forward") }
    Shortcut { sequence: "Alt+Left"; onActivated: win.runAction("back") }
    Shortcut { sequence: "Alt+Right"; onActivated: win.runAction("forward") }
    Shortcut { sequence: "Ctrl+F"; onActivated: { if (win.pane !== "") win.show(""); searchField.forceActiveFocus(); } }
    Shortcut { sequence: "Ctrl+R"; onActivated: win.runAction("refresh") }
    Shortcut { sequence: "Ctrl+Shift+L"; onActivated: win.runAction("debug") }
    Shortcut { sequence: "Ctrl+Shift+W"; enabled: win.windowButtons; onActivated: win.runAction("window-actions") }


    // Everything that is drawn sits in one item, so that a picture of the window can be taken (--shot)
    Item {
        id: scene
        anchors.fill: parent
        Rectangle { anchors.fill: parent; color: FiliTheme.background; z: -1 }

        // ---- Header -----------------------------------------------------------------------------------------------------
        Rectangle {
            id: toolbar
            FiliWindowDecor {}
            width: parent.width
            height: win.showHeader ? FiliTheme.toolbarHeight : 0
            visible: win.showHeader
            color: win.attending ? FiliTheme.accentColor : FiliTheme.background
            MouseArea { anchors.fill: parent; z: -1; enabled: win.attending; onClicked: win.attentionText = "" }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: FiliTheme.borderWidth; color: FiliTheme.divider }
            FiliNavCapsule {
                id: nav
                anchors { left: parent.left; leftMargin: FiliTheme.margin; verticalCenter: parent.verticalCenter }
                canBack: win.backStack.length > 0
                canForward: win.forwardStack.length > 0
                backTip: Fili.tr("Back")
                forwardTip: Fili.tr("Forward")
                ink: win.attending ? win.onAccent : FiliTheme.text
                onBack: win.runAction("back")
                onForward: win.runAction("forward")
            }
            FiliIconButton {
                id: showAll
                anchors { left: nav.right; leftMargin: FiliTheme.space2; verticalCenter: parent.verticalCenter }
                // The icon of the open pane, the same as its tile on the grid; the grid itself on the home page
                // (scripts/check-header-icon.py)
                name: win.current ? win.current.icon : "grid"
                tip: Fili.tr("Show All")
                hint: "Ctrl+L"
                enabledState: win.pane !== ""
                ink: win.attending ? win.onAccent : FiliTheme.text
                onClicked: win.runAction("home")
            }
            Text {
                anchors { left: showAll.right; leftMargin: FiliTheme.space3; right: searchField.left; rightMargin: FiliTheme.space3; verticalCenter: parent.verticalCenter }
                elide: Text.ElideRight
                text: win.current ? win.current.label : "Réglages"
                font.family: FiliTheme.font
                font.pixelSize: FiliTheme.sizeList
                font.weight: FiliTheme.weightAccent
                color: win.attending ? win.onAccent : FiliTheme.text
            }
            FiliTextField {
                id: searchField
                width: Math.min(200, toolbar.width / 3)
                anchors { right: liaButton.visible ? liaButton.left : windowButton.visible ? windowButton.left : parent.right; rightMargin: liaButton.visible || windowButton.visible ? FiliTheme.space3 : FiliTheme.margin; verticalCenter: parent.verticalCenter }
                search: true
                clearable: true
                placeholder: Fili.tr("Search")
                onTextEdited: if (win.pane !== "") win.show("")
                onAccepted: win.openFirstMatch()
                onTextChanged: Qt.callLater(win.publishContext)
            }
            Rectangle {
                id: closeButton
                visible: win.windowButtons
                anchors { right: parent.right; rightMargin: (toolbar.height - height) / 2; verticalCenter: parent.verticalCenter }
                width: 28
                height: 24
                radius: FiliTheme.radiusControl
                color: closeArea.pressed ? FiliTheme.danger : closeArea.containsMouse ? FiliTheme.alpha(FiliTheme.danger, 0.75) : "transparent"
                WindowGlyph { anchors.centerIn: parent; kind: "close"; width: 16; height: 16; color: closeArea.containsMouse ? "#ffffff" : win.attending ? win.onAccent : FiliTheme.text }
                MouseArea { id: closeArea; anchors.fill: parent; hoverEnabled: true; onClicked: win.quit() }
                Accessible.role: Accessible.Button
                Accessible.name: Fili.tr("Close window")
            }
            FiliWindowButton {
                id: windowButton
                visible: win.windowButtons
                panel: windowPanel
                anchors { right: closeButton.left; rightMargin: FiliTheme.space1; verticalCenter: parent.verticalCenter }
                ink: win.attending ? win.onAccent : FiliTheme.text
                hoverColor: win.attending ? win.tintHover : FiliTheme.hoverFill
            }
            FiliLiaButton {
                id: liaButton
                visible: Fili.liaAvailable()
                anchors { right: windowButton.visible ? windowButton.left : parent.right; rightMargin: windowButton.visible ? FiliTheme.space1 : FiliTheme.margin; verticalCenter: parent.verticalCenter }
                ink: win.attending ? win.onAccent : FiliTheme.text
            }
        }

        // ---- The grid, or the open pane -------------------------------------------------------------------------------
        Item {
            id: body
            anchors { top: toolbar.bottom; bottom: debug.top; left: parent.left; right: parent.right }
            HomeGrid {
                id: home
                anchors.fill: parent
                visible: win.pane === ""
                entries: win.paneList
                categories: win.categories
                query: searchField.text
                onOpened: id => win.show(id)
            }
            Flickable {
                id: paneView
                anchors.fill: parent
                visible: win.pane !== ""
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: paneColumn.height + 2 * FiliTheme.space5
                Column {
                    id: paneColumn
                    y: FiliTheme.space5
                    width: Math.min(600, paneView.width - 2 * FiliTheme.margin)
                    x: (paneView.width - width) / 2
                    spacing: FiliTheme.space5
                    // A command of the distribution is not installed: say which one and how to get it, never what it
                    // would have read (no "PipeWire is not running" when only fili-sound is missing)
                    MissingNote {
                        width: parent.width
                        visible: win.missing !== null
                        programs: win.missing ? win.missing.programs : []
                        blocking: win.blocked
                        onRetry: panes.load(win.pane)
                    }
                    Loader {
                        id: loader
                        width: parent.width
                        active: !win.blocked
                        source: win.current ? Qt.resolvedUrl(win.current.file + ".qml") : ""
                        onLoaded: { item.host = win; paneView.contentY = 0; }
                    }
                }
                KineticScroll {}
            }
            FiliScrollBar { flick: paneView; visible: win.pane !== ""; anchors { top: paneView.top; bottom: paneView.bottom; right: paneView.right } }
            FiliEmptyState {
                anchors.fill: parent
                visible: win.pane === "" && home.first() === ""
                text: Fili.tr("No setting matches “%1”").replace("%1", searchField.text)
            }
        }

        FiliDebugPanel {
            id: debug
            anchors { bottom: statusbar.top; left: parent.left; right: parent.right }
        }

        // ---- Footer -----------------------------------------------------------------------------------------------------
        Rectangle {
            id: statusbar
            anchors.bottom: parent.bottom
            width: parent.width
            height: win.footerShown ? FiliTheme.statusHeight : 0
            visible: win.footerShown
            color: win.attending ? FiliTheme.accentColor : FiliTheme.backgroundDeep
            Rectangle { width: parent.width; height: FiliTheme.borderWidth; color: FiliTheme.divider }
            MouseArea { anchors.fill: parent; enabled: win.attending; onClicked: win.attentionText = "" }
            Text {
                anchors { left: parent.left; leftMargin: FiliTheme.margin; right: progress.visible ? progress.left : parent.right; rightMargin: FiliTheme.space3; verticalCenter: parent.verticalCenter }
                elide: Text.ElideRight
                text: win.statusText()
                font.family: FiliTheme.font
                font.pixelSize: FiliTheme.sizeSmall
                font.weight: win.attending || (win.problem !== "" && !win.busy) ? FiliTheme.weightAccent : Font.Normal
                color: win.attending ? win.onAccent : win.problem !== "" && !win.busy ? FiliTheme.danger : FiliTheme.textSecondary
            }
            FiliProgressBar {
                id: progress
                visible: win.busy && !win.attending
                indeterminate: true
                anchors { right: parent.right; rightMargin: FiliTheme.margin; verticalCenter: parent.verticalCenter }
            }
        }

        FiliWindowPanel {
            id: windowPanel
            anchorRight: width - (toolbar.height - closeButton.height) / 2
            anchorTop: toolbar.height + 1
        }
        FiliAboutCard {
            id: about
            appName: "Réglages"
            tagline: Fili.tr("The settings of this computer")
            iconSource: "qrc:/qt/qml/Fili/Settings/icons/fili-settings.svg"
        }
        FiliDialog {
            id: confirm
            objectName: "confirm"
            property string text
            property string setting
            property string value
            cardWidth: 420
            cancelLabel: Fili.tr("Cancel")
            onAccepted: win.set(setting, value)
            Text {
                width: parent.width
                wrapMode: Text.Wrap
                text: confirm.text
                font.family: FiliTheme.font
                font.pixelSize: FiliTheme.size
                color: FiliTheme.textSecondary
            }
        }
        // A change of a screen that can leave nothing to see goes back by itself (src/screens.rs, which counts even without
        // this window); shown on any pane, and when the change came from elsewhere (fili-settings set)
        FiliDialog {
            id: displayConfirm
            objectName: "displayConfirm"
            readonly property var change: { const d = win.valuesOf("displays"); return d && d.pending ? d.pending : null; }
            property int seconds: 0
            cardWidth: 420
            title: Fili.tr("Keep these display settings?")
            confirmLabel: Fili.tr("Keep")
            cancelLabel: Fili.tr("Go Back")
            onChangeChanged: {
                if (change) {
                    seconds = change.left;
                    if (!visible)
                        open();
                } else if (visible) {
                    close();
                    settled.restart();
                }
            }
            onAccepted: win.set("set-display", "confirm")
            onRejected: win.set("set-display", "revert")
            Text {
                width: parent.width
                wrapMode: Text.Wrap
                text: displayConfirm.seconds > 0 ? Fili.tr("The screen goes back to what it was in %1 s.").replace("%1", displayConfirm.seconds) : Fili.tr("The screen goes back to what it was.")
                font.family: FiliTheme.font
                font.pixelSize: FiliTheme.size
                color: FiliTheme.textSecondary
            }
            // The screens take a moment to be back
            Timer {
                id: settled
                interval: 1500
                onTriggered: panes.load("displays")
            }
            Timer {
                interval: 1000
                repeat: true
                running: displayConfirm.visible
                // At zero the screens go back without this window: read them until it is done
                onTriggered: {
                    displayConfirm.seconds = Math.max(0, displayConfirm.seconds - 1);
                    if (displayConfirm.seconds === 0)
                        panes.load("displays");
                }
            }
        }
        FiliTooltip { id: tooltip }
    }
}
