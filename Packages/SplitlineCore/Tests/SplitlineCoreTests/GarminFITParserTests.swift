import Foundation
import Testing
@testable import SplitlineCore

@Suite("Garmin FIT Binary Parser & Writer Tests")
struct GarminFITParserTests {
    @Test("Round-trip RaceSession to binary .FIT and back preserves lap count, durations, and HR")
    func testFITRoundTrip() throws {
        let full = DemoDataFactory.sampleSessions().first { $0.format == .fullRace }!
        let fitData = GarminFITWriter.makeFITData(from: full)

        #expect(fitData.count > 100)
        let summary = try GarminFITParser.parseSummary(from: fitData)
        #expect(summary.laps.count == full.segments.count)
        #expect(Int((summary.sessionElapsedSeconds ?? 0).rounded()) == Int(full.totalDuration.rounded()))

        let imported = try GarminFITParser.importRaceSession(
            from: fitData,
            title: "Roundtrip Test",
            division: .openMen
        )
        #expect(imported.source == .garminFITImport)
        #expect(imported.segments.count == full.segments.count)
        #expect(imported.segments.first?.averageHeartRate == full.segments.first?.averageHeartRate)
    }

    @Test("Invalid FIT header throws invalidMagicSignature")
    func testInvalidMagicRejected() {
        let bad = Data(repeating: 0x11, count: 64)
        #expect(throws: GarminFITError.invalidMagicSignature) {
            _ = try GarminFITParser.parseSummary(from: bad)
        }
    }

    @Test("File smaller than 14 bytes throws fileTooSmall")
    func testTooSmallRejected() {
        let tiny = Data([14, 0x20, 0x00])
        #expect(throws: GarminFITError.fileTooSmall) {
            _ = try GarminFITParser.parseSummary(from: tiny)
        }
    }

    @Test("Big-endian FIT lap definition and developer-data field skipping decode cleanly")
    func testBigEndianAndDeveloperDataSkipping() throws {
        // Payload: Big-endian Lap definition (local 0) with developer-data flag (0x20) + 1 lap data record
        var payload = Data()
        payload.append(contentsOf: [
            0x60,       // Definition (0x40) + Developer Data Flag (0x20), local 0
            0x00,       // Reserved
            0x01,       // Architecture = 1 (Big-Endian)
            0x00, 19,   // Global message 19 (lap) in BE
            4,          // 4 standard fields
            7, 4, 0x86, // total_elapsed_time (ms)
            8, 4, 0x86, // total_timer_time (ms)
            9, 4, 0x86, // total_distance (cm)
            15, 1, 0x02,// avg_heart_rate
            1,          // 1 developer field
            0, 2, 0     // dev field index 0, size 2 bytes, dev data index 0
        ])
        // Data record local 0: 245,000 ms (245s), 245,000 ms, 100,000 cm (1000m), HR 164, 2 dev bytes (0xAA, 0xBB)
        let elapsedMs: UInt32 = 245_000
        let distCm: UInt32 = 100_000
        payload.append(0x00)
        payload.append(contentsOf: withUnsafeBytes(of: elapsedMs.bigEndian) { Array($0) })
        payload.append(contentsOf: withUnsafeBytes(of: elapsedMs.bigEndian) { Array($0) })
        payload.append(contentsOf: withUnsafeBytes(of: distCm.bigEndian) { Array($0) })
        payload.append(164)
        payload.append(contentsOf: [0xAA, 0xBB])

        var header = Data([14, 0x20, 0x5C, 0x08])
        let dataSize = UInt32(payload.count)
        header.append(contentsOf: withUnsafeBytes(of: dataSize.littleEndian) { Array($0) })
        header.append(contentsOf: Array(".FIT".utf8))
        header.append(contentsOf: [0x00, 0x00]) // header CRC placeholder (parser reads stream bounds)

        var fit = Data()
        fit.append(header)
        fit.append(payload)

        let summary = try GarminFITParser.parseSummary(from: fit)
        #expect(summary.laps.count == 1)
        #expect(summary.laps[0].elapsedSeconds == 245.0)
        #expect(summary.laps[0].distanceMeters == 1000.0)
        #expect(summary.laps[0].avgHeartRate == 164)
    }
}
