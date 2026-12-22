#pragma once

#include <QObject>
#include <QtQml/qqmlregistration.h>

// What this build and platform can do, so QML can hide what is missing
// (no sound module in a web build, no speech engine, ...).
class Features : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(bool sound READ sound CONSTANT)
    Q_PROPERTY(bool speech READ speech CONSTANT)
    Q_PROPERTY(bool web READ web CONSTANT)

public:
    explicit Features(QObject *parent = nullptr) : QObject(parent) {}

    bool sound() const
    {
#ifdef SPROUT_HAVE_SOUND
        return true;
#else
        return false;
#endif
    }
    bool speech() const
    {
#ifdef SPROUT_HAVE_TTS
        return true;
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
};
