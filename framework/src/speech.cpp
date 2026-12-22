#include "speech.h"

#ifdef SPROUT_HAVE_TTS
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

void Speech::say(const QString &text)
{
#ifdef SPROUT_HAVE_TTS
    ensureEngine();
    if (m_tts->state() == QTextToSpeech::Error)
        return;
    m_tts->stop();
    m_tts->say(text);
#else
    Q_UNUSED(text);
#endif
}

void Speech::stop()
{
#ifdef SPROUT_HAVE_TTS
    if (m_tts)
        m_tts->stop();
#endif
}
