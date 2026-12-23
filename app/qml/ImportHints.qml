// Never instantiated. Activities are plain resources that the build's
// import scanner doesn't read, so the QML modules they (and the framework)
// use are listed here. Static builds (WebAssembly) link these plugins and
// the deploy step copies them.
import QtQuick
import QtQuick.Shapes
import QtQuick.Window
import QtQml.Models
import ClickLearn

QtObject {}
