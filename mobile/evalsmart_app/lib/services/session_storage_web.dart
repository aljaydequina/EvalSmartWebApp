import 'dart:html' as html;

// sessionStorage belongs to one browser tab: a refresh keeps it, other tabs
// keep their own sign-in, and closing the tab removes it.
String? readSession(String key) => html.window.sessionStorage[key];

void writeSession(String key, String value) =>
    html.window.sessionStorage[key] = value;

void removeSession(String key) => html.window.sessionStorage.remove(key);
