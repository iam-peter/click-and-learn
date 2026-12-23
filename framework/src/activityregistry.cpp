#include "activityregistry.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>
#include <QUrl>
#include <algorithm>

namespace {
QStringList &extraPaths()
{
    static QStringList paths;
    return paths;
}

QUrl urlFor(const QString &path)
{
    if (path.startsWith(QLatin1Char(':')))
        return QUrl(QStringLiteral("qrc") + path);
    return QUrl::fromLocalFile(QFileInfo(path).absoluteFilePath());
}
} // namespace

void ActivityRegistry::addSearchPath(const QString &path)
{
    extraPaths() << path;
}

ActivityRegistry::ActivityRegistry(QObject *parent)
    : QAbstractListModel(parent)
{
    reload();
}

void ActivityRegistry::reload()
{
    beginResetModel();
    m_items.clear();

    QStringList dirs{QStringLiteral(":/activities")};
    const QString env = qEnvironmentVariable("CLICKLEARN_ACTIVITY_PATH");
    dirs << env.split(QDir::listSeparator(), Qt::SkipEmptyParts);
    dirs << extraPaths();
    dirs << QStandardPaths::writableLocation(QStandardPaths::AppDataLocation)
                + QStringLiteral("/activities");

    QHash<QString, int> index;
    for (const QString &dir : std::as_const(dirs))
        scanDir(dir, index);

    std::stable_sort(m_items.begin(), m_items.end(), [](const QVariantMap &a, const QVariantMap &b) {
        const int oa = a.value(QStringLiteral("order"), 1000).toInt();
        const int ob = b.value(QStringLiteral("order"), 1000).toInt();
        if (oa != ob)
            return oa < ob;
        return a.value(QStringLiteral("title")).toString()
               < b.value(QStringLiteral("title")).toString();
    });

    endResetModel();
    emit changed();
}

void ActivityRegistry::scanDir(const QString &root, QHash<QString, int> &index)
{
    const QDir dir(root);
    if (!dir.exists())
        return;

    const QStringList subs = dir.entryList(QDir::Dirs | QDir::NoDotAndDotDot, QDir::Name);
    for (const QString &sub : subs) {
        const QString base = dir.filePath(sub) + QLatin1Char('/');
        QFile file(base + QStringLiteral("activity.json"));
        if (!file.open(QIODevice::ReadOnly))
            continue;

        QJsonParseError error;
        const QJsonDocument doc = QJsonDocument::fromJson(file.readAll(), &error);
        if (error.error != QJsonParseError::NoError || !doc.isObject()) {
            qWarning("Click & Learn: skipping %s: %s", qPrintable(file.fileName()),
                     qPrintable(error.errorString()));
            continue;
        }

        QVariantMap m = doc.object().toVariantMap();
        const QString id = m.value(QStringLiteral("id"), sub).toString();
        m[QStringLiteral("id")] = id;
        m[QStringLiteral("title")] = m.value(QStringLiteral("title"), id);
        m[QStringLiteral("category")] = m.value(QStringLiteral("category"), QStringLiteral("other"));
        m[QStringLiteral("baseUrl")] = urlFor(base);
        m[QStringLiteral("source")] = urlFor(base + m.value(QStringLiteral("main"), QStringLiteral("Main.qml")).toString());
        m[QStringLiteral("icon")] = urlFor(base + m.value(QStringLiteral("icon"), QStringLiteral("icon.svg")).toString());
        m[QStringLiteral("levelCount")] = std::max<qsizetype>(1, m.value(QStringLiteral("levels")).toList().size());

        if (const auto it = index.constFind(id); it != index.cend()) {
            m_items[*it] = m;
        } else {
            index.insert(id, int(m_items.size()));
            m_items << m;
        }
    }
}

int ActivityRegistry::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : int(m_items.size());
}

QVariant ActivityRegistry::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() >= m_items.size())
        return {};
    const QVariantMap &m = m_items.at(index.row());
    if (role == ManifestRole)
        return m;
    const QByteArray key = roleNames().value(role);
    return key.isEmpty() ? QVariant() : m.value(QString::fromLatin1(key));
}

QHash<int, QByteArray> ActivityRegistry::roleNames() const
{
    return {
        {IdRole, "id"},
        {TitleRole, "title"},
        {DescriptionRole, "description"},
        {CategoryRole, "category"},
        {IconRole, "icon"},
        {AccentRole, "accent"},
        {LevelCountRole, "levelCount"},
        {ManifestRole, "manifest"},
    };
}

QStringList ActivityRegistry::categories() const
{
    QStringList result;
    for (const QVariantMap &m : m_items) {
        const QString c = m.value(QStringLiteral("category")).toString();
        if (!result.contains(c))
            result << c;
    }
    return result;
}

QVariantMap ActivityRegistry::get(const QString &id) const
{
    for (const QVariantMap &m : m_items) {
        if (m.value(QStringLiteral("id")).toString() == id)
            return m;
    }
    return {};
}

QVariantList ActivityRegistry::list(const QString &category) const
{
    QVariantList result;
    for (const QVariantMap &m : m_items) {
        if (category.isEmpty() || m.value(QStringLiteral("category")).toString() == category)
            result << m;
    }
    return result;
}
