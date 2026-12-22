#include "activityregistry.h"

#include <QCommandLineParser>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlExpression>
#include <QQuickWindow>
#include <QTimer>
#include <QtQml/qqmlextensionplugin.h>

Q_IMPORT_QML_PLUGIN(SproutPlugin)

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("Sprout"));
    app.setOrganizationName(QStringLiteral("Sprout"));
    app.setApplicationVersion(QStringLiteral("0.1.0"));

    QCommandLineParser parser;
    parser.setApplicationDescription(QStringLiteral("Learning activities for kids"));
    parser.addHelpOption();
    parser.addVersionOption();
    const QCommandLineOption activityOpt(QStringLiteral("activity"), QStringLiteral("Open an activity directly."), QStringLiteral("id"));
    const QCommandLineOption levelOpt(QStringLiteral("level"), QStringLiteral("Start at this level."), QStringLiteral("n"));
    const QCommandLineOption themeOpt(QStringLiteral("theme"), QStringLiteral("Use this theme for this run."), QStringLiteral("name"));
    const QCommandLineOption pathOpt(QStringLiteral("activities"), QStringLiteral("Extra folder with activities (repeatable)."), QStringLiteral("dir"));
    const QCommandLineOption sizeOpt(QStringLiteral("size"), QStringLiteral("Window size, e.g. 1280x800."), QStringLiteral("WxH"));
    const QCommandLineOption shotOpt(QStringLiteral("screenshot"), QStringLiteral("Save a screenshot after --delay ms, then quit."), QStringLiteral("file"));
    const QCommandLineOption delayOpt(QStringLiteral("delay"), QStringLiteral("Delay before the screenshot (default 1500)."), QStringLiteral("ms"), QStringLiteral("1500"));
    const QCommandLineOption evalOpt(QStringLiteral("eval"), QStringLiteral("QML/JS to evaluate on the window halfway to the screenshot."), QStringLiteral("js"));
    parser.addOptions({activityOpt, levelOpt, themeOpt, pathOpt, sizeOpt, shotOpt, delayOpt, evalOpt});
    parser.process(app);

    for (const QString &path : parser.values(pathOpt))
        ActivityRegistry::addSearchPath(path);

    QVariantMap launch{
        {QStringLiteral("activity"), parser.value(activityOpt)},
        {QStringLiteral("level"), parser.value(levelOpt).toInt()},
        {QStringLiteral("theme"), parser.value(themeOpt)},
    };
    if (const QStringList wh = parser.value(sizeOpt).split(QLatin1Char('x')); wh.size() == 2) {
        launch[QStringLiteral("width")] = wh[0].toInt();
        launch[QStringLiteral("height")] = wh[1].toInt();
    }

    QQmlApplicationEngine engine;
    engine.setInitialProperties({{QStringLiteral("launch"), launch}});
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.loadFromModule("SproutApp", "Main");
    if (engine.rootObjects().isEmpty())
        return 1;

    // Scripted runs for testing and docs.
    if (parser.isSet(shotOpt)) {
        auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().constFirst());
        const int delay = parser.value(delayOpt).toInt();
        if (parser.isSet(evalOpt)) {
            QTimer::singleShot(delay / 2, window, [&engine, window, code = parser.value(evalOpt)] {
                QQmlExpression expr(engine.rootContext(), window, code);
                const QVariant result = expr.evaluate();
                if (expr.hasError())
                    qWarning() << "eval:" << expr.error().toString();
                else if (result.isValid())
                    qInfo() << "eval:" << result;
            });
        }
        QTimer::singleShot(delay, window, [window, file = parser.value(shotOpt)] {
            if (!window->grabWindow().save(file))
                qWarning("Could not save %s", qPrintable(file));
            QCoreApplication::quit();
        });
    }

    return app.exec();
}
