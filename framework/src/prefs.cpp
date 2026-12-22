#include "prefs.h"

#include <QSettings>

Prefs::Prefs(QObject *parent)
    : QObject(parent)
{
    QSettings s;
    m_sound = s.value(QStringLiteral("prefs/sound"), true).toBool();
    m_voice = s.value(QStringLiteral("prefs/voice"), true).toBool();
    m_theme = s.value(QStringLiteral("prefs/theme"), QStringLiteral("meadow")).toString();
    m_fullscreen = s.value(QStringLiteral("prefs/fullscreen"), false).toBool();
}

void Prefs::setSound(bool on)
{
    if (on == m_sound)
        return;
    m_sound = on;
    QSettings().setValue(QStringLiteral("prefs/sound"), on);
    emit soundChanged();
}

void Prefs::setVoice(bool on)
{
    if (on == m_voice)
        return;
    m_voice = on;
    QSettings().setValue(QStringLiteral("prefs/voice"), on);
    emit voiceChanged();
}

void Prefs::setTheme(const QString &name)
{
    if (name == m_theme)
        return;
    m_theme = name;
    QSettings().setValue(QStringLiteral("prefs/theme"), name);
    emit themeChanged();
}

void Prefs::setFullscreen(bool on)
{
    if (on == m_fullscreen)
        return;
    m_fullscreen = on;
    QSettings().setValue(QStringLiteral("prefs/fullscreen"), on);
    emit fullscreenChanged();
}
