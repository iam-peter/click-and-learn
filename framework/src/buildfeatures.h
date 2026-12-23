#pragma once

#include <QObject>
#include <QtQml/qqmlregistration.h>

// What this build and platform can do, so QML can hide what is missing
// (no sound module in a web build, ...).
class Features : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(bool sound READ sound CONSTANT)
    Q_PROPERTY(bool web READ web CONSTANT)

public:
    explicit Features(QObject *parent = nullptr) : QObject(parent) {}

    // Scripted runs (screenshots, tests) stay silent.
    static void setMuted(bool muted) { s_muted = muted; }

    bool sound() const
    {
#ifdef CLICKLEARN_HAVE_SOUND
        return !s_muted;
#else
        return false;
#endif
    }
    bool web() const
    {
#ifdef Q_OS_WASM
        return true;
#else
        return false;
#endif
    }

private:
    static inline bool s_muted = false;
};
