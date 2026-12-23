qt_add_executable(clicklearn main.cpp)

qt_add_qml_module(clicklearn
    URI ClickLearnApp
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
        qml/ImportHints.qml
)

# Built-in activities: every file under activities/ lands at :/activities/...
file(GLOB_RECURSE ACTIVITY_FILES CONFIGURE_DEPENDS "${PROJECT_SOURCE_DIR}/activities/*")
qt_add_resources(clicklearn clicklearn_activities
    PREFIX "/"
    BASE "${PROJECT_SOURCE_DIR}"
    FILES ${ACTIVITY_FILES}
)

target_link_libraries(clicklearn PRIVATE ClickLearnFramework ClickLearnFrameworkplugin Qt6::Quick)

set_target_properties(clicklearn PROPERTIES
    WIN32_EXECUTABLE TRUE
    MACOSX_BUNDLE TRUE
    MACOSX_BUNDLE_BUNDLE_NAME "Click & Learn"
    MACOSX_BUNDLE_GUI_IDENTIFIER org.clicklearn.app
)

# `cmake --install` produces a self-contained folder (or clicklearn.app) with
# Qt's libraries, plugins and QML modules next to the program.
if(NOT EMSCRIPTEN)
    install(TARGETS clicklearn
        BUNDLE DESTINATION .
        RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
    qt_generate_deploy_qml_app_script(
        TARGET clicklearn
        OUTPUT_SCRIPT deploy_script
        NO_TRANSLATIONS)
    install(SCRIPT ${deploy_script})
endif()
