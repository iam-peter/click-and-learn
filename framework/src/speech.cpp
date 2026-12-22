#include "speech.h"

#ifdef SPROUT_HAVE_TTS
#include <QLocale>
#include <QTextToSpeech>
#endif

Speech::Speech(QObject *parent)
    : QObject(parent)
{
    ensureEngine();
}

void Speech::ensureEngine()
{
#ifdef SPROUT_HAVE_TTS
    if (m_tts)
        return;
    m_tts = new QTextToSpeech(this);
    m_tts->setRate(-0.15);
    m_tts->setPitch(0.15);
    connect(m_tts, &QTextToSpeech::stateChanged, this, &Speech::availableChanged);
#endif
}

bool Speech::available() const
{
#ifdef SPROUT_HAVE_TTS
    return m_tts && m_tts->state() != QTextToSpeech::Error;
#else
    return false;
#endif
}

void Speech::say(const QString &text, const QString &locale)
{
#ifdef SPROUT_HAVE_TTS
    ensureEngine();
    if (m_tts->state() == QTextToSpeech::Error)
        return;
    m_tts->stop();
    if (locale != m_locale) {
        m_locale = locale;
        m_tts->setLocale(locale.isEmpty() ? QLocale::system() : QLocale(locale));
    }
    m_tts->say(text);
#else
    Q_UNUSED(text);
    Q_UNUSED(locale);
#endif
}

void Speech::stop()
{
#ifdef SPROUT_HAVE_TTS
    if (m_tts)
        m_tts->stop();
#endif
}
