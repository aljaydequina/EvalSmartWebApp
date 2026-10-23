// The Android app keeps its sign-in in memory only, so closing the app still
// signs out. Only the web build stores the session (see session_storage_web).
String? readSession(String key) => null;

void writeSession(String key, String value) {}

void removeSession(String key) {}
