qt_add_executable(sprout main.cpp)

qt_add_qml_module(sprout
    URI SproutApp
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/HomeScreen.qml
        qml/ActivityCard.qml
        qml/ActivityPage.qml
        qml/Celebration.qml
        qml/HelpPanel.qml
        qml/SettingsPanel.qml
        qml/Panel.qml
)

# Built-in activities: every file under activities/ lands at :/activities/...
file(GLOB_RECURSE ACTIVITY_FILES CONFIGURE_DEPENDS "${PROJECT_SOURCE_DIR}/activities/*")
qt_add_resources(sprout sprout_activities
    PREFIX "/"
    BASE "${PROJECT_SOURCE_DIR}"
    FILES ${ACTIVITY_FILES}
)

target_link_libraries(sprout PRIVATE SproutFramework SproutFrameworkplugin Qt6::Quick)

set_target_properties(sprout PROPERTIES
    WIN32_EXECUTABLE TRUE
    MACOSX_BUNDLE TRUE
)
