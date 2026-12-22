# The Sprout framework: everything an activity needs, nothing app specific.
# Exposed to QML as `import Sprout`.

qt_add_library(SproutFramework STATIC)

set_source_files_properties(
    qml/Theme.qml
    qml/Content.qml
    qml/Rng.qml
    qml/Sfx.qml
    PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(SproutFramework
    URI Sprout
    VERSION 1.0
    OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/qml/Sprout
    SOURCES
        src/activityregistry.h src/activityregistry.cpp
        src/progressstore.h src/progressstore.cpp
        src/prefs.h src/prefs.cpp
        src/speech.h src/speech.cpp
    QML_FILES
        qml/Theme.qml
        qml/Content.qml
        qml/Rng.qml
        qml/Sfx.qml
        qml/ActivityBase.qml
        qml/ChunkyButton.qml
        qml/ChoiceGrid.qml
        qml/Icon.qml
        qml/ShapeItem.qml
        qml/Dots.qml
        qml/Mascot.qml
        qml/Backdrop.qml
        qml/Feedback.qml
        qml/Confetti.qml
        qml/Pips.qml
        qml/Toggle.qml
    RESOURCES
        sounds/pop.wav
        sounds/good.wav
        sounds/bad.wav
        sounds/click.wav
        sounds/levelup.wav
        sounds/snap.wav
        sounds/flip.wav
        sounds/plop.wav
        sounds/note0.wav
        sounds/note1.wav
        sounds/note2.wav
        sounds/note3.wav
        sounds/note4.wav
        sounds/note5.wav
        fonts/Andika-Regular.ttf
        fonts/Andika-Bold.ttf
        fonts/PlaywriteDESAS.ttf
)

target_include_directories(SproutFramework PUBLIC src)
target_link_libraries(SproutFramework PUBLIC
    Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickShapes Qt6::Multimedia)

if(TARGET Qt6::TextToSpeech)
    target_link_libraries(SproutFramework PRIVATE Qt6::TextToSpeech)
    target_compile_definitions(SproutFramework PRIVATE SPROUT_HAVE_TTS)
endif()
