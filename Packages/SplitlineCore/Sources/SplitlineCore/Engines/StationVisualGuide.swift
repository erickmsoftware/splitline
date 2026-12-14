import Foundation

// MARK: - Station Visual Form Guides & Judge Standard Metadata

public struct FormCalloutPin: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let stepIndex: Int
    public let tag: String
    public let x: Double
    public let y: Double

    public init(id: String, stepIndex: Int, tag: String, x: Double, y: Double) {
        self.id = id
        self.stepIndex = stepIndex
        self.tag = tag
        self.x = x
        self.y = y
    }
}

public struct FormStandardComparison: Hashable, Codable, Sendable {
    public let ruleBadge: String
    public let validHeadline: String
    public let validCue: String
    public let noRepHeadline: String
    public let noRepCue: String

    public init(
        ruleBadge: String,
        validHeadline: String,
        validCue: String,
        noRepHeadline: String,
        noRepCue: String
    ) {
        self.ruleBadge = ruleBadge
        self.validHeadline = validHeadline
        self.validCue = validCue
        self.noRepHeadline = noRepHeadline
        self.noRepCue = noRepCue
    }
}

public struct StationVisualGuide: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let station: HybridStation
    public let assetName: String
    public let focusMuscles: [String]
    public let calloutPins: [FormCalloutPin]
    public let standardComparison: FormStandardComparison

    public init(
        id: String,
        station: HybridStation,
        assetName: String,
        focusMuscles: [String],
        calloutPins: [FormCalloutPin],
        standardComparison: FormStandardComparison
    ) {
        self.id = id
        self.station = station
        self.assetName = assetName
        self.focusMuscles = focusMuscles
        self.calloutPins = calloutPins
        self.standardComparison = standardComparison
    }
}

public enum StationVisualGuideEngine: Sendable {
    public static func allGuides(for division: RaceDivision, useMetric: Bool = true) -> [StationVisualGuide] {
        HybridStation.allCases.map { guide(for: $0, division: division, useMetric: useMetric) }
    }

    public static func guide(
        for station: HybridStation,
        division: RaceDivision,
        useMetric: Bool = true
    ) -> StationVisualGuide {
        let spec = division.stationSpec(for: station, useMetric: useMetric)

        switch station {
        case .skiErg:
            return StationVisualGuide(
                id: "guide-skierg",
                station: .skiErg,
                assetName: "station_skierg",
                focusMuscles: ["LATS", "TRICEPS", "CORE"],
                calloutPins: [
                    FormCalloutPin(id: "skierg-01", stepIndex: 0, tag: "TALL HINGE", x: 0.40, y: 0.34),
                    FormCalloutPin(id: "skierg-02", stepIndex: 1, tag: "LAT DRIVE", x: 0.46, y: 0.56),
                    FormCalloutPin(id: "skierg-03", stepIndex: 2, tag: "ZERO MAT", x: 0.58, y: 0.52)
                ],
                standardComparison: FormStandardComparison(
                    ruleBadge: "MONITOR ZERO · \(spec)",
                    validHeadline: "Both feet on mat until monitor shows 0 m",
                    validCue: "Wait for the Concept2 screen to tick cleanly down to 0 m remaining while staying inside the floor mat before dropping the handles.",
                    noRepHeadline: "Stepping off at 1–3 m flywheel coast",
                    noRepCue: "Leaving the erg before the monitor registers 0 m forces the judge to call you back or issue a time penalty."
                )
            )

        case .sledPush:
            let laneLength = useMetric ? "12.5 m" : "41 ft"
            return StationVisualGuide(
                id: "guide-sledpush",
                station: .sledPush,
                assetName: "station_sledpush",
                focusMuscles: ["QUADS", "GLUTES", "CALVES"],
                calloutPins: [
                    FormCalloutPin(id: "sledpush-01", stepIndex: 0, tag: "LOCK ARMS", x: 0.58, y: 0.36),
                    FormCalloutPin(id: "sledpush-02", stepIndex: 1, tag: "45° DRIVE", x: 0.34, y: 0.62),
                    FormCalloutPin(id: "sledpush-03", stepIndex: 2, tag: "CLEAR LINE", x: 0.84, y: 0.78)
                ],
                standardComparison: FormStandardComparison(
                    ruleBadge: "4 × \(laneLength) · \(spec)",
                    validHeadline: "Front sled plate crosses turn line cleanly",
                    validCue: "Drive two extra short steps until the entire front metal edge of the sled clears the white \(laneLength) end line.",
                    noRepHeadline: "Front runners stop short or touching line",
                    noRepCue: "Leaving the sled with even 5 cm short of clearing the turn line triggers an immediate judge re-push or penalty."
                )
            )

        case .sledPull:
            let laneLength = useMetric ? "12.5 m" : "41 ft"
            return StationVisualGuide(
                id: "guide-sledpull",
                station: .sledPull,
                assetName: "station_sledpull",
                focusMuscles: ["POSTERIOR", "LATS", "GRIP"],
                calloutPins: [
                    FormCalloutPin(id: "sledpull-01", stepIndex: 0, tag: "INSIDE BOX", x: 0.67, y: 0.75),
                    FormCalloutPin(id: "sledpull-02", stepIndex: 1, tag: "LOW HINGE", x: 0.76, y: 0.42),
                    FormCalloutPin(id: "sledpull-03", stepIndex: 2, tag: "COIL ROPE", x: 0.35, y: 0.56)
                ],
                standardComparison: FormStandardComparison(
                    ruleBadge: "BOX BOUNDARY · \(laneLength)",
                    validHeadline: "Both feet remain completely inside standing box",
                    validCue: "Keep shoes clear inside the white box perimeter lines while walking back, coiling slack rope aside without stepping out.",
                    noRepHeadline: "Heel or toe crosses white standing-box border",
                    noRepCue: "Stepping on or outside the boundary line while pulling incurs an automatic judge warning followed by a 5 m / 15 s penalty."
                )
            )

        case .burpeeBroadJump:
            let stepTolerance = useMetric ? "30 cm" : "1 ft"
            return StationVisualGuide(
                id: "guide-bbj",
                station: .burpeeBroadJump,
                assetName: "station_bbj",
                focusMuscles: ["GLUTES", "CHEST", "HIP FLEXORS"],
                calloutPins: [
                    FormCalloutPin(id: "bbj-01", stepIndex: 0, tag: "CHEST TOUCH", x: 0.24, y: 0.72),
                    FormCalloutPin(id: "bbj-02", stepIndex: 1, tag: "BEHIND LINE", x: 0.43, y: 0.76),
                    FormCalloutPin(id: "bbj-03", stepIndex: 2, tag: "TWO-FOOT HOP", x: 0.65, y: 0.34)
                ],
                standardComparison: FormStandardComparison(
                    ruleBadge: "TAKEOFF LINE · \(spec)",
                    validHeadline: "Chest touches floor; jump from behind hand line",
                    validCue: "Plant hands within \(stepTolerance) behind toes, touch chest cleanly, step up without crossing hands, and jump off two feet together.",
                    noRepHeadline: "Stepping past hands before takeoff or no chest touch",
                    noRepCue: "Advancing feet ahead of your hand line before jumping or doing a single-foot lunge hop invalidates the rep."
                )
            )

        case .row:
            return StationVisualGuide(
                id: "guide-row",
                station: .row,
                assetName: "station_row",
                focusMuscles: ["QUADS", "HIPS", "MID-BACK"],
                calloutPins: [
                    FormCalloutPin(id: "row-01", stepIndex: 0, tag: "BALL STRAP", x: 0.55, y: 0.68),
                    FormCalloutPin(id: "row-02", stepIndex: 1, tag: "LEG DRIVE", x: 0.31, y: 0.48),
                    FormCalloutPin(id: "row-03", stepIndex: 2, tag: "ZERO EXIT", x: 0.66, y: 0.34)
                ],
                standardComparison: FormStandardComparison(
                    ruleBadge: "SEQUENCE & ZERO · \(spec)",
                    validHeadline: "Legs → hips → arms drive; wait for 0 m",
                    validCue: "Drive heels smoothly with straight arms first, then finish lean and handle pull; wait for 0 m on screen before unstrapping.",
                    noRepHeadline: "Unstrapping while coasting at 1–2 m remaining",
                    noRepCue: "Kicking out of foot straps early or letting go before 0 m pauses exit clearance until 1,000 m completes."
                )
            )

        case .farmersCarry:
            return StationVisualGuide(
                id: "guide-farmers",
                station: .farmersCarry,
                assetName: "station_farmers",
                focusMuscles: ["FOREARMS", "TRAPS", "OBLIQUES"],
                calloutPins: [
                    FormCalloutPin(id: "farmers-01", stepIndex: 0, tag: "PACK SCAPS", x: 0.49, y: 0.25),
                    FormCalloutPin(id: "farmers-02", stepIndex: 1, tag: "CLEAR KNEES", x: 0.44, y: 0.62),
                    FormCalloutPin(id: "farmers-03", stepIndex: 2, tag: "TIDY RESET", x: 0.58, y: 0.82)
                ],
                standardComparison: FormStandardComparison(
                    ruleBadge: "BELL CONTROL · \(spec)",
                    validHeadline: "Control bells down together on brief rest",
                    validCue: "Carry upright with quiet shoulders; if resetting grip, hinge neatly to place both bells vertically on the lane without tossing.",
                    noRepHeadline: "Dropping or rolling kettlebells forward",
                    noRepCue: "Throwing or dropping kettlebells from hip height incurs a judge safety violation and mandatory penalty."
                )
            )

        case .sandbagLunges:
            let hoverGap = useMetric ? "2 cm" : "1 in"
            return StationVisualGuide(
                id: "guide-lunges",
                station: .sandbagLunges,
                assetName: "station_lunges",
                focusMuscles: ["GLUTES", "QUADS", "SPINAL ERECTORS"],
                calloutPins: [
                    FormCalloutPin(id: "lunges-01", stepIndex: 0, tag: "HIGH TRAPS", x: 0.51, y: 0.28),
                    FormCalloutPin(id: "lunges-02", stepIndex: 1, tag: "KNEE TOUCH", x: 0.45, y: 0.85),
                    FormCalloutPin(id: "lunges-03", stepIndex: 2, tag: "TALL DRIVE", x: 0.62, y: 0.56)
                ],
                standardComparison: FormStandardComparison(
                    ruleBadge: "KNEE STANDARD · \(spec)",
                    validHeadline: "Rear knee kisses turf cleanly every rep",
                    validCue: "Keep sandbag centered across both shoulders, lower smoothly until trailing knee taps carpet, and extend upright at full stance.",
                    noRepHeadline: "Rear knee hovers \(hoverGap) above carpet or bag drops",
                    noRepCue: "Shallow knee reps require an in-place re-lunge; dropping the sandbag triggers a penalty and second drop risks DQ."
                )
            )

        case .wallBalls:
            let reps = (division == .openWomen || division == .doublesWomen) ? 75 : 100
            let heightLabel: String = {
                switch division {
                case .openWomen, .doublesWomen, .proWomen:
                    return useMetric ? "2.70 m" : "9 ft"
                default:
                    return useMetric ? "3.00 m" : "10 ft"
                }
            }()
            return StationVisualGuide(
                id: "guide-wallballs",
                station: .wallBalls,
                assetName: "station_wallballs",
                focusMuscles: ["QUADS", "DELTS", "CORE"],
                calloutPins: [
                    FormCalloutPin(id: "wallballs-01", stepIndex: 0, tag: "CHEST CATCH", x: 0.50, y: 0.52),
                    FormCalloutPin(id: "wallballs-02", stepIndex: 1, tag: "HIP < KNEE", x: 0.40, y: 0.72),
                    FormCalloutPin(id: "wallballs-03", stepIndex: 2, tag: "CENTER HIT", x: 0.65, y: 0.21)
                ],
                standardComparison: FormStandardComparison(
                    ruleBadge: "\(reps) REPS · \(heightLabel) TARGET",
                    validHeadline: "Hip crease breaks below knee + clean center hit",
                    validCue: "Catch close to chest, squat below parallel (hip crease lower than top of knee), then throw smoothly into the circular target center.",
                    noRepHeadline: "Shallow quarter-squat or ball misses target rim",
                    noRepCue: "Any rep where hip crease stays at/above knee level or ball drops low off target is loudly no-repped by the rig judge."
                )
            )
        }
    }
}
