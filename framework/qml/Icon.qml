import QtQuick
import QtQuick.Shapes
import Sprout

// Line icons drawn on a 24x24 grid with round caps.
Item {
    id: icon

    property string name
    property color color: Theme.ink
    property real size: 24
    property real stroke: 2.6

    implicitWidth: size
    implicitHeight: size

    readonly property var paths: ({
        home: "M3.5 11 L12 3.8 L20.5 11 M6 9 V20 H18 V9 M10 20 V14.5 H14 V20",
        help: "M8.8 9 A3.3 3.3 0 1 1 13.4 12 C12.5 12.5 12 13.1 12 14.2 V14.6 M12 18.6 L12 18.7",
        // the arrow's corner sits exactly on the arc's end (at -45 degrees,
        // where the arc runs down-right), so the head points along it
        restart: "M19.3 12 A7.3 7.3 0 1 1 17.16 6.84 M17.16 3.14 V6.84 H13.46",
        settings: "M4 7 H20 M4 17 H20 M9 4.5 V9.5 M15 14.5 V19.5",
        left: "M15 4.5 L7.5 12 L15 19.5",
        right: "M9 4.5 L16.5 12 L9 19.5",
        close: "M6 6 L18 18 M18 6 L6 18",
        play: "M8 4.8 L19 12 L8 19.2 Z",
        check: "M4.8 12.6 L9.8 17.4 L19.2 6.8",
        speaker: "M3.8 9.2 H7.5 L12.5 5 V19 L7.5 14.8 H3.8 Z M15.8 9 Q17.8 12 15.8 15 M18.6 6.4 Q22.4 12 18.6 17.6",
        star: "M12 3 L14.6 8.6 L20.6 9.2 L16 13.3 L17.4 19.2 L12 16.1 L6.6 19.2 L8 13.3 L3.4 9.2 L9.4 8.6 Z",
        lock: "M6 11 H18 V20 H6 Z M8.5 11 V8 A3.5 3.5 0 0 1 15.5 8 V11",
        moon: "M19 14.5 A7.5 7.5 0 1 1 9.5 5 A6 6 0 0 0 19 14.5 Z",
        sun: "M12 8 A4 4 0 1 1 11.99 8 Z M12 2.5 V4.5 M12 19.5 V21.5 M2.5 12 H4.5 M19.5 12 H21.5 M5.3 5.3 L6.7 6.7 M17.3 17.3 L18.7 18.7 M5.3 18.7 L6.7 17.3 M17.3 6.7 L18.7 5.3",
        expand: "M4 9 V4 H9 M15 4 H20 V9 M20 15 V20 H15 M9 20 H4 V15"
    })
    readonly property var filled: ["play", "star"]

    Shape {
        width: 24
        height: 24
        scale: icon.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: icon.color
            strokeWidth: icon.stroke
            fillColor: icon.filled.indexOf(icon.name) >= 0 ? icon.color : "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: icon.paths[icon.name] || "" }
        }
    }
}
