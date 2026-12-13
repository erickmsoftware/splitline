import Foundation
import Testing
@testable import SplitlineCore

@Suite("Station Visual Guide Engine Tests")
struct StationVisualGuideTests {
    @Test("All 8 stations provide valid asset names, 3 bounded callout pins, and unit/division-aware comparisons")
    func allStationsHaveCompleteVisualGuides() {
        let metricOpenMen = StationVisualGuideEngine.allGuides(for: .openMen, useMetric: true)
        let imperialOpenWomen = StationVisualGuideEngine.allGuides(for: .openWomen, useMetric: false)

        #expect(metricOpenMen.count == 8)
        #expect(imperialOpenWomen.count == 8)

        let expectedAssets = Set([
            "station_skierg",
            "station_sledpush",
            "station_sledpull",
            "station_bbj",
            "station_row",
            "station_farmers",
            "station_lunges",
            "station_wallballs"
        ])

        for guide in metricOpenMen {
            #expect(expectedAssets.contains(guide.assetName))
            #expect(!guide.focusMuscles.isEmpty)
            #expect(guide.calloutPins.count == 3)
            #expect(guide.calloutPins.map(\.stepIndex) == [0, 1, 2])
            for pin in guide.calloutPins {
                #expect(!pin.tag.isEmpty)
                #expect(pin.x >= 0.05 && pin.x <= 0.95)
                #expect(pin.y >= 0.05 && pin.y <= 0.95)
            }
            #expect(!guide.standardComparison.ruleBadge.isEmpty)
            #expect(!guide.standardComparison.validHeadline.isEmpty)
            #expect(!guide.standardComparison.noRepHeadline.isEmpty)
        }

        let metricSled = metricOpenMen.first(where: { $0.station == .sledPush })!
        let imperialSled = imperialOpenWomen.first(where: { $0.station == .sledPush })!
        #expect(metricSled.standardComparison.ruleBadge.contains("12.5 m"))
        #expect(imperialSled.standardComparison.ruleBadge.contains("41 ft"))

        let menWallBalls = metricOpenMen.first(where: { $0.station == .wallBalls })!
        let womenWallBalls = imperialOpenWomen.first(where: { $0.station == .wallBalls })!
        #expect(menWallBalls.standardComparison.ruleBadge.contains("100 REPS"))
        #expect(menWallBalls.standardComparison.ruleBadge.contains("3.00 m"))
        #expect(womenWallBalls.standardComparison.ruleBadge.contains("75 REPS"))
        #expect(womenWallBalls.standardComparison.ruleBadge.contains("9 ft"))
    }
}
