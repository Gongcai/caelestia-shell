#pragma once

#include "configlist.hpp"
#include "configobject.hpp"

#include <qstring.h>
#include <qstringlist.h>

namespace caelestia::config {

using Qt::StringLiterals::operator""_s;

class DockApp : public ConfigObject {
    Q_OBJECT
    QML_ANONYMOUS

    CONFIG_PROPERTY(QString, id)
    CONFIG_PROPERTY(QString, name)
    CONFIG_PROPERTY(QString, comment)
    CONFIG_PROPERTY(QString, icon)

public:
    explicit DockApp(QObject* parent = nullptr)
        : ConfigObject(parent) {}

    [[nodiscard]] QStringList identityKeys() const override { return { u"id"_s }; }
};

CONFIG_LIST_TYPE(DockApp, DockAppList)

class DockConfig : public ConfigObject {
    Q_OBJECT
    QML_ANONYMOUS

    CONFIG_PROPERTY(bool, enabled, true)
    CONFIG_PROPERTY(QString, position, u"bottom"_s)
    CONFIG_PROPERTY(bool, onTop, true)
    CONFIG_PROPERTY(int, elementSize, 44)
    CONFIG_PROPERTY(bool, floating, false)
    CONFIG_PROPERTY(bool, background, true)
    CONFIG_PROPERTY(bool, exclusive, false)
    CONFIG_PROPERTY(bool, autohide, false)
    CONFIG_PROPERTY(bool, smartAutohide, true)
    CONFIG_PROPERTY(int, autohideTimeout, 1000)
    CONFIG_PROPERTY(bool, overrideBoundsCorrection, false)
    CONFIG_PROPERTY(bool, enableScrolling, false)
    CONFIG_PROPERTY(int, visibleElements, 7)
    CONFIG_PROPERTY(int, hoverScale, 120)
    CONFIG_PROPERTY(bool, cascadeScale, false)
    CONFIG_PROPERTY(bool, focusRunning, true)
    CONFIG_PROPERTY(bool, showRunningIndicators, true)
    CONFIG_PROPERTY(bool, showRunningApps, false)
    CONFIG_PROPERTY(QString, runningScope, u"auto"_s)
    CONFIG_LIST(DockAppList, apps)

public:
    explicit DockConfig(QObject* parent = nullptr)
        : ConfigObject(parent) {}
};

} // namespace caelestia::config
