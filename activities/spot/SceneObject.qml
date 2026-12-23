import QtQuick
import QtQuick.Shapes
import ClickLearn

// One garden thing in the paper-cut style: flat shapes with a darker lip
// underneath. `o` is a scene object (see Scene.js), `k` pixels per scene
// unit. Drawn inside its box; flippable kinds face right unless flipped.
Item {
    id: obj

    required property var o
    property real k: 50

    readonly property string kind: o.kind
    readonly property color tint: Theme.accent(o.c)
    readonly property real d: Math.max(1.5, k * 0.03)    // lip depth
    readonly property bool flipped: o.flip && (kind === "bird" || kind === "house"
                                               || kind === "snail" || kind === "duck")
    readonly property color brown: Theme.dark ? "#A9774A" : "#9C6B3F"
    readonly property color cloudColor: Theme.dark ? "#DADCF2" : "#FFFFFF"
    readonly property color beak: "#FF8A3D"
    readonly property color eye: "#2A2B47"

    x: (o.x - o.w / 2) * k
    y: (o.y - o.h / 2) * k
    width: o.w * k
    height: o.h * k

    transform: Scale { origin.x: obj.width / 2; xScale: obj.flipped ? -1 : 1 }

    // A rounded rectangle (or ellipse) with its lip. Fractions of the box.
    component Cut: Item {
        id: cut
        property real fx: 0
        property real fy: 0
        property real fw: 1
        property real fh: 1
        property color color
        property bool round: true
        property real corner: 0.2
        property bool lip: true
        x: fx * obj.width; y: fy * obj.height
        width: fw * obj.width; height: fh * obj.height
        Rectangle {
            visible: cut.lip
            y: obj.d
            width: parent.width; height: parent.height
            radius: cut.round ? Math.min(width, height) / 2 : Math.min(width, height) * cut.corner
            color: Theme.lip(cut.color)
        }
        Rectangle {
            width: parent.width; height: parent.height
            radius: cut.round ? Math.min(width, height) / 2 : Math.min(width, height) * cut.corner
            color: cut.color
        }
    }

    // A polygon in 0..100 box coordinates, with its lip.
    component Poly: Item {
        id: poly
        property string path
        property color color
        property bool lip: true
        width: obj.width; height: obj.height
        Repeater {
            model: poly.lip ? 2 : 1
            delegate: Shape {
                required property int index
                readonly property bool under: poly.lip && index === 0
                width: 100; height: 100
                y: under ? obj.d : 0
                preferredRendererType: Shape.CurveRenderer
                transform: Scale { xScale: poly.width / 100; yScale: poly.height / 100 }
                ShapePath {
                    fillColor: under ? Theme.lip(poly.color) : poly.color
                    strokeColor: "transparent"
                    PathSvg { path: poly.path }
                }
            }
        }
    }

    component Sun: Item {
        anchors.fill: parent
        Repeater {
            model: 8
            delegate: Rectangle {
                required property int index
                width: obj.width * 0.13; height: obj.height * 0.2
                radius: width / 2
                x: (obj.width - width) / 2
                y: 0
                color: Theme.lip(Theme.accent(1))
                transform: Rotation { origin.x: obj.width * 0.065; origin.y: obj.height / 2; angle: index * 45 }
            }
        }
        Cut { fx: 0.2; fy: 0.2; fw: 0.6; fh: 0.6; color: Theme.accent(1) }
        Cut { fx: 0.38; fy: 0.42; fw: 0.06; fh: 0.08; color: obj.eye; lip: false }
        Cut { fx: 0.56; fy: 0.42; fw: 0.06; fh: 0.08; color: obj.eye; lip: false }
        Cut { fx: 0.42; fy: 0.56; fw: 0.16; fh: 0.06; color: Theme.lip(Theme.accent(1)); lip: false }
    }

    component Cloud: Item {
        anchors.fill: parent
        Cut { fx: 0.04; fy: 0.42; fw: 0.92; fh: 0.5; color: obj.cloudColor }
        Cut { fx: 0.1; fy: 0.3; fw: 0.36; fh: 0.6; color: obj.cloudColor; lip: false }
        Cut { fx: 0.3; fy: 0.04; fw: 0.44; fh: 0.8; color: obj.cloudColor; lip: false }
        Cut { fx: 0.56; fy: 0.26; fw: 0.34; fh: 0.6; color: obj.cloudColor; lip: false }
    }

    component Bird: Item {
        anchors.fill: parent
        Poly { path: "M4 46 L26 58 L22 80 Z"; color: Theme.lip(obj.tint) }        // tail
        Cut { fx: 0.12; fy: 0.36; fw: 0.62; fh: 0.58; color: obj.tint }
        Cut { fx: 0.54; fy: 0.08; fw: 0.34; fh: 0.44; color: obj.tint }
        Poly { path: "M86 24 L100 32 L86 40 Z"; color: obj.beak }
        Cut { fx: 0.7; fy: 0.2; fw: 0.07; fh: 0.09; color: obj.eye; lip: false }
        Poly { path: "M26 56 Q40 30 62 52 Q46 70 26 56 Z"; color: Qt.lighter(obj.tint, 1.2); lip: false }
    }

    component Butterfly: Item {
        anchors.fill: parent
        Cut { fx: 0.02; fy: 0.04; fw: 0.46; fh: 0.54; color: obj.tint }
        Cut { fx: 0.52; fy: 0.04; fw: 0.46; fh: 0.54; color: obj.tint }
        Cut { fx: 0.1; fy: 0.5; fw: 0.36; fh: 0.44; color: Qt.lighter(obj.tint, 1.18) }
        Cut { fx: 0.54; fy: 0.5; fw: 0.36; fh: 0.44; color: Qt.lighter(obj.tint, 1.18) }
        Cut { fx: 0.18; fy: 0.18; fw: 0.12; fh: 0.16; color: Theme.surface; lip: false }
        Cut { fx: 0.7; fy: 0.18; fw: 0.12; fh: 0.16; color: Theme.surface; lip: false }
        Cut { fx: 0.45; fy: 0.16; fw: 0.1; fh: 0.76; color: obj.eye; lip: false }
    }

    component Tree: Item {
        anchors.fill: parent
        Cut { fx: 0.4; fy: 0.55; fw: 0.2; fh: 0.45; color: obj.brown; round: false; corner: 0.3 }
        Cut { fx: 0.0; fy: 0.22; fw: 0.6; fh: 0.45; color: obj.tint }
        Cut { fx: 0.4; fy: 0.22; fw: 0.6; fh: 0.45; color: obj.tint }
        Cut { fx: 0.1; fy: 0.0; fw: 0.8; fh: 0.6; color: obj.tint }
        Cut { fx: 0.24; fy: 0.1; fw: 0.16; fh: 0.12; color: Qt.lighter(obj.tint, 1.2); lip: false }
    }

    component House: Item {
        anchors.fill: parent
        Cut { fx: 0.64; fy: 0.1; fw: 0.12; fh: 0.3; color: Theme.lip(obj.roofColor); round: false; corner: 0.1 }
        Cut { fx: 0.12; fy: 0.44; fw: 0.76; fh: 0.56; color: obj.tint; round: false; corner: 0.06 }
        Poly { path: "M3 48 L50 8 L97 48 Z"; color: obj.roofColor }
        Cut { fx: 0.22; fy: 0.64; fw: 0.2; fh: 0.36; color: obj.brown; round: false; corner: 0.2; lip: false }
        Cut { fx: 0.36; fy: 0.8; fw: 0.03; fh: 0.04; color: Theme.accent(1); lip: false }
        Cut { fx: 0.54; fy: 0.56; fw: 0.24; fh: 0.22; color: "#CFEAFF"; round: false; corner: 0.12; lip: false }
        Cut { fx: 0.655; fy: 0.56; fw: 0.02; fh: 0.22; color: obj.brown; round: false; lip: false }
        Cut { fx: 0.54; fy: 0.66; fw: 0.24; fh: 0.02; color: obj.brown; round: false; lip: false }
    }
    readonly property color roofColor: Theme.dark ? "#B2554A" : "#C0604F"

    component Flower: Item {
        anchors.fill: parent
        Cut { fx: 0.44; fy: 0.4; fw: 0.12; fh: 0.6; color: Theme.leaf; round: false; corner: 0.5 }
        Cut { fx: 0.52; fy: 0.62; fw: 0.4; fh: 0.12; color: Theme.leaf; lip: false }
        Repeater {
            model: 5
            delegate: Cut {
                required property int index
                readonly property real a: index * 2 * Math.PI / 5 - Math.PI / 2
                fw: 0.5; fh: 0.25
                fx: 0.5 + Math.cos(a) * 0.27 - 0.25
                fy: 0.25 + Math.sin(a) * 0.135 - 0.125
                color: obj.tint
            }
        }
        Cut { fx: 0.32; fy: 0.16; fw: 0.36; fh: 0.18; color: "#FFE27A" }
    }

    component Fence: Item {
        anchors.fill: parent
        Cut { fx: 0.0; fy: 0.3; fw: 1; fh: 0.14; color: Theme.lip(obj.tint); round: false; corner: 0.3 }
        Cut { fx: 0.0; fy: 0.66; fw: 1; fh: 0.14; color: Theme.lip(obj.tint); round: false; corner: 0.3 }
        Repeater {
            model: 5
            delegate: Cut {
                required property int index
                fx: 0.03 + index * 0.21; fy: 0.04; fw: 0.11; fh: 0.96
                color: obj.tint; round: false; corner: 0.5
            }
        }
    }

    component Pond: Item {
        anchors.fill: parent
        Cut { fx: 0; fy: 0; fw: 1; fh: 0.9; color: Qt.tint(Theme.surface, Theme.alpha(Theme.accent(3), 0.7)) }
        Cut { fx: 0.16; fy: 0.18; fw: 0.5; fh: 0.26; color: Qt.tint(Theme.surface, Theme.alpha(Theme.accent(3), 0.4)); lip: false }
        Cut { fx: 0.62; fy: 0.36; fw: 0.2; fh: 0.36; color: Theme.leaf }
    }

    component PipItem: Mascot {
        anchors.fill: parent
        color: obj.tint
        idle: false
    }

    component Mushroom: Item {
        anchors.fill: parent
        Cut { fx: 0.34; fy: 0.45; fw: 0.32; fh: 0.55; color: "#F6E6C8"; round: false; corner: 0.3 }
        Poly { path: "M4 58 C4 4 96 4 96 58 Z"; color: obj.tint }
        Cut { fx: 0.24; fy: 0.26; fw: 0.14; fh: 0.14; color: "#FFFFFF"; lip: false }
        Cut { fx: 0.56; fy: 0.16; fw: 0.16; fh: 0.16; color: "#FFFFFF"; lip: false }
        Cut { fx: 0.7; fy: 0.36; fw: 0.1; fh: 0.1; color: "#FFFFFF"; lip: false }
    }

    component Snail: Item {
        anchors.fill: parent
        Cut { fx: 0.78; fy: 0.04; fw: 0.04; fh: 0.44; color: "#D9B07A"; round: false; lip: false }
        Cut { fx: 0.88; fy: 0.04; fw: 0.04; fh: 0.44; color: "#D9B07A"; round: false; lip: false }
        Cut { fx: 0.75; fy: 0.0; fw: 0.1; fh: 0.14; color: obj.eye; lip: false }
        Cut { fx: 0.85; fy: 0.0; fw: 0.1; fh: 0.14; color: obj.eye; lip: false }
        Cut { fx: 0.04; fy: 0.7; fw: 0.92; fh: 0.28; color: "#E9C79A" }
        Cut { fx: 0.72; fy: 0.4; fw: 0.24; fh: 0.58; color: "#E9C79A" }
        Cut { fx: 0.1; fy: 0.06; fw: 0.56; fh: 0.8; color: obj.tint }
        Cut { fx: 0.24; fy: 0.26; fw: 0.3; fh: 0.42; color: Qt.lighter(obj.tint, 1.25); lip: false }
        Cut { fx: 0.32; fy: 0.38; fw: 0.13; fh: 0.18; color: obj.tint; lip: false }
    }

    component Bush: Item {
        anchors.fill: parent
        readonly property color g: Theme.lip(Theme.leaf)
        Cut { fx: 0.0; fy: 0.36; fw: 0.44; fh: 0.62; color: parent.g }
        Cut { fx: 0.56; fy: 0.36; fw: 0.44; fh: 0.62; color: parent.g }
        Cut { fx: 0.2; fy: 0.02; fw: 0.6; fh: 0.96; color: parent.g }
        Repeater {
            model: [[0.2, 0.5], [0.42, 0.24], [0.62, 0.56], [0.78, 0.44], [0.36, 0.7]]
            delegate: Cut {
                required property var modelData
                fx: modelData[0]; fy: modelData[1]; fw: 0.09; fh: 0.14
                color: Theme.accent(0); lip: false
            }
        }
    }

    component Duck: Item {
        anchors.fill: parent
        Cut { fx: 0.04; fy: 0.44; fw: 0.8; fh: 0.54; color: obj.tint }
        Poly { path: "M4 60 L0 40 L20 52 Z"; color: obj.tint }
        Cut { fx: 0.5; fy: 0.04; fw: 0.4; fh: 0.46; color: obj.tint }
        Poly { path: "M86 22 L100 30 L86 38 Z"; color: obj.beak }
        Cut { fx: 0.7; fy: 0.16; fw: 0.07; fh: 0.09; color: obj.eye; lip: false }
        Cut { fx: 0.2; fy: 0.56; fw: 0.42; fh: 0.24; color: Qt.lighter(obj.tint, 1.2); lip: false }
    }

    Loader {
        anchors.fill: parent
        sourceComponent: {
            switch (obj.kind) {
            case "sun": return sunC
            case "cloud": return cloudC
            case "bird": return birdC
            case "butterfly": return butterflyC
            case "tree": return treeC
            case "house": return houseC
            case "flower": return flowerC
            case "fence": return fenceC
            case "pond": return pondC
            case "pip": return pipC
            case "mushroom": return mushroomC
            case "snail": return snailC
            case "bush": return bushC
            case "duck": return duckC
            }
            return null
        }
    }
    Component { id: sunC; Sun {} }
    Component { id: cloudC; Cloud {} }
    Component { id: birdC; Bird {} }
    Component { id: butterflyC; Butterfly {} }
    Component { id: treeC; Tree {} }
    Component { id: houseC; House {} }
    Component { id: flowerC; Flower {} }
    Component { id: fenceC; Fence {} }
    Component { id: pondC; Pond {} }
    Component { id: pipC; PipItem {} }
    Component { id: mushroomC; Mushroom {} }
    Component { id: snailC; Snail {} }
    Component { id: bushC; Bush {} }
    Component { id: duckC; Duck {} }
}
