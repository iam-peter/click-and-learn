#pragma once

#include <QAbstractListModel>
#include <QStringList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

// Finds activities and exposes their manifests.
//
// An activity is a folder holding an `activity.json` manifest, a QML entry
// file (default `Main.qml`, its root an ActivityBase) and an icon (default
// `icon.svg`). Folders are searched in this order, later ones overriding an
// activity of the same id, so a checkout on disk can shadow a built-in one:
//
//   1. :/activities                 (compiled into the app)
//   2. $CLICKLEARN_ACTIVITY_PATH        (colon separated)
//   3. paths given with addSearchPath() / --activities
//   4. <AppDataLocation>/activities (user installed)
class ActivityRegistry : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QStringList categories READ categories NOTIFY changed)
    Q_PROPERTY(int count READ count NOTIFY changed)

public:
    enum Roles {
        IdRole = Qt::UserRole + 1,
        TitleRole,
        DescriptionRole,
        CategoryRole,
        IconRole,
        AccentRole,
        LevelCountRole,
        ManifestRole,
    };

    explicit ActivityRegistry(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    int count() const { return int(m_items.size()); }
    QStringList categories() const;

    // The full manifest of one activity, with resolved `source`, `icon`,
    // `baseUrl` and `levelCount` entries. Empty if the id is unknown.
    Q_INVOKABLE QVariantMap get(const QString &id) const;
    // All manifests of a category, or all of them for an empty category.
    Q_INVOKABLE QVariantList list(const QString &category = {}) const;
    Q_INVOKABLE void reload();

    static void addSearchPath(const QString &path);

signals:
    void changed();

private:
    void scanDir(const QString &root, QHash<QString, int> &index);

    QList<QVariantMap> m_items;
};
