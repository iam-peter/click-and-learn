#pragma once

#include <QObject>
#include <QtQml/qqmlregistration.h>

class QTextToSpeech;

// Spoken prompts ("Find the letter B"). Degrades to silence when Qt was
// built without TextToSpeech or no speech engine is running.
class Speech : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(bool available READ available NOTIFY availableChanged)

public:
    explicit Speech(QObject *parent = nullptr);

    bool available() const;

    Q_INVOKABLE void say(const QString &text);
    Q_INVOKABLE void stop();

signals:
    void availableChanged();

private:
    void ensureEngine();

    QTextToSpeech *m_tts = nullptr;
};
