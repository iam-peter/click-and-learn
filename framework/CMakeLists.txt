# The Sprout framework: everything an activity needs, nothing app specific.
# Exposed to QML as `import Sprout`.

qt_add_library(SproutFramework STATIC)

# Sound needs Qt Multimedia, which not every kit has (WebAssembly often
# doesn't). Without it the sound files and players are left out and
# Features.sound is false.
set(SPROUT_SOUND_FILES "")
if(TARGET Qt6::Multimedia)
    set(SPROUT_SOUND_QML qml/SoundBank.qml)
    foreach(name pop good bad click levelup snap flip plop note0 note1 note2 note3 note4 note5)
        list(APPEND SPROUT_SOUND_FILES sounds/${name}.wav)
    endforeach()
endif()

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
        src/buildfeatures.h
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
        ${SPROUT_SOUND_QML}
    RESOURCES
        ${SPROUT_SOUND_FILES}
        fonts/Andika-Regular.ttf
        fonts/Andika-Bold.ttf
        fonts/PlaywriteDESAS.ttf
)

target_include_directories(SproutFramework PUBLIC src)
target_link_libraries(SproutFramework PUBLIC
    Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickShapes)

if(TARGET Qt6::Multimedia)
    target_link_libraries(SproutFramework PUBLIC Qt6::Multimedia)
    target_compile_definitions(SproutFramework PUBLIC SPROUT_HAVE_SOUND)
endif()

if(TARGET Qt6::TextToSpeech)
    target_link_libraries(SproutFramework PRIVATE Qt6::TextToSpeech)
    target_compile_definitions(SproutFramework PUBLIC SPROUT_HAVE_TTS)
endif()
