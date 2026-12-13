import Foundation

// MARK: - Binary Garmin FIT Parser & Writer

public enum GarminFITError: Error, LocalizedError, Sendable {
    case fileTooSmall
    case invalidMagicSignature
    case truncatedRecordData
    case noLapOrSessionRecords

    public var errorDescription: String? {
        switch self {
        case .fileTooSmall: "File is smaller than a valid FIT header."
        case .invalidMagicSignature: "Missing .FIT binary header signature."
        case .truncatedRecordData: "FIT record stream ended unexpectedly."
        case .noLapOrSessionRecords: "FIT file contained no readable lap or session records."
        }
    }
}

public struct ParsedFITLap: Hashable, Sendable {
    public let index: Int
    public let elapsedSeconds: TimeInterval
    public let timerSeconds: TimeInterval
    public let distanceMeters: Double
    public let avgHeartRate: Int?
    public let maxHeartRate: Int?

    public init(
        index: Int,
        elapsedSeconds: TimeInterval,
        timerSeconds: TimeInterval,
        distanceMeters: Double,
        avgHeartRate: Int?,
        maxHeartRate: Int?
    ) {
        self.index = index
        self.elapsedSeconds = elapsedSeconds
        self.timerSeconds = timerSeconds
        self.distanceMeters = distanceMeters
        self.avgHeartRate = avgHeartRate
        self.maxHeartRate = maxHeartRate
    }
}

public struct ParsedFITSummary: Hashable, Sendable {
    public let laps: [ParsedFITLap]
    public let sessionElapsedSeconds: TimeInterval?
    public let sessionAvgHeartRate: Int?
    public let totalDistanceMeters: Double

    public init(
        laps: [ParsedFITLap],
        sessionElapsedSeconds: TimeInterval?,
        sessionAvgHeartRate: Int?,
        totalDistanceMeters: Double
    ) {
        self.laps = laps
        self.sessionElapsedSeconds = sessionElapsedSeconds
        self.sessionAvgHeartRate = sessionAvgHeartRate
        self.totalDistanceMeters = totalDistanceMeters
    }
}

public enum GarminFITParser {
    private struct FieldDef {
        let number: UInt8
        let size: Int
        let baseType: UInt8
    }

    private struct LocalDefinition {
        let globalMessageNumber: UInt16
        let isBigEndian: Bool
        let fields: [FieldDef]
        let developerFieldBytes: Int
    }

    public static func parseSummary(from data: Data) throws -> ParsedFITSummary {
        guard data.count >= 14 else {
            throw GarminFITError.fileTooSmall
        }
        let headerSize = Int(data[0])
        guard headerSize >= 12, data.count >= headerSize + 2 else {
            throw GarminFITError.fileTooSmall
        }
        // Bytes 8..11 must spell ".FIT"
        let magic = String(bytes: data[8..<12], encoding: .ascii)
        guard magic == ".FIT" else {
            throw GarminFITError.invalidMagicSignature
        }

        let dataSize = Int(readUInt32LE(data, offset: 4))
        let streamStart = headerSize
        let streamEnd = min(data.count, streamStart + dataSize)
        guard streamEnd > streamStart else {
            throw GarminFITError.truncatedRecordData
        }

        var definitions: [UInt8: LocalDefinition] = [:]
        var laps: [ParsedFITLap] = []
        var sessionElapsed: TimeInterval?
        var sessionAvgHR: Int?
        var sessionDistance: Double = 0

        var cursor = streamStart
        while cursor < streamEnd {
            let recordHeader = data[cursor]
            cursor += 1

            if (recordHeader & 0x80) != 0 {
                // Compressed timestamp header: bits 5-6 carry local message type
                let localType = (recordHeader >> 5) & 0x03
                guard let def = definitions[localType] else {
                    throw GarminFITError.truncatedRecordData
                }
                try decodeDataRecord(
                    data: data,
                    cursor: &cursor,
                    streamEnd: streamEnd,
                    definition: def,
                    laps: &laps,
                    sessionElapsed: &sessionElapsed,
                    sessionAvgHR: &sessionAvgHR,
                    sessionDistance: &sessionDistance
                )
            } else {
                let isDefinition = (recordHeader & 0x40) != 0
                let hasDeveloperData = (recordHeader & 0x20) != 0
                let localType = recordHeader & 0x0F

                if isDefinition {
                    // 1 byte reserved, 1 byte architecture, 2 bytes global msg num, 1 byte num fields
                    guard cursor + 5 <= streamEnd else {
                        throw GarminFITError.truncatedRecordData
                    }
                    cursor += 1 // reserved
                    let arch = data[cursor]
                    cursor += 1
                    let isBigEndian = (arch == 1)
                    let globalMesgNum = readUInt16(data, offset: cursor, bigEndian: isBigEndian)
                    cursor += 2
                    let fieldCount = Int(data[cursor])
                    cursor += 1

                    guard cursor + fieldCount * 3 <= streamEnd else {
                        throw GarminFITError.truncatedRecordData
                    }
                    var fields: [FieldDef] = []
                    fields.reserveCapacity(fieldCount)
                    for _ in 0..<fieldCount {
                        let num = data[cursor]
                        let size = Int(data[cursor + 1])
                        let base = data[cursor + 2]
                        cursor += 3
                        fields.append(FieldDef(number: num, size: size, baseType: base))
                    }

                    var devBytes = 0
                    if hasDeveloperData {
                        guard cursor + 1 <= streamEnd else {
                            throw GarminFITError.truncatedRecordData
                        }
                        let devCount = Int(data[cursor])
                        cursor += 1
                        guard cursor + devCount * 3 <= streamEnd else {
                            throw GarminFITError.truncatedRecordData
                        }
                        for _ in 0..<devCount {
                            devBytes += Int(data[cursor + 1])
                            cursor += 3
                        }
                    }

                    definitions[localType] = LocalDefinition(
                        globalMessageNumber: globalMesgNum,
                        isBigEndian: isBigEndian,
                        fields: fields,
                        developerFieldBytes: devBytes
                    )
                } else {
                    guard let def = definitions[localType] else {
                        throw GarminFITError.truncatedRecordData
                    }
                    try decodeDataRecord(
                        data: data,
                        cursor: &cursor,
                        streamEnd: streamEnd,
                        definition: def,
                        laps: &laps,
                        sessionElapsed: &sessionElapsed,
                        sessionAvgHR: &sessionAvgHR,
                        sessionDistance: &sessionDistance
                    )
                }
            }
        }

        guard !laps.isEmpty || sessionElapsed != nil else {
            throw GarminFITError.noLapOrSessionRecords
        }

        let totalDist = sessionDistance > 0 ? sessionDistance : laps.reduce(0.0) { $0 + $1.distanceMeters }
        return ParsedFITSummary(
            laps: laps,
            sessionElapsedSeconds: sessionElapsed,
            sessionAvgHeartRate: sessionAvgHR,
            totalDistanceMeters: totalDist
        )
    }

    public static func importRaceSession(
        from data: Data,
        title: String = "Garmin FIT Import",
        division: RaceDivision = .openMen,
        plan: RacePlan? = nil
    ) throws -> RaceSession {
        let summary = try parseSummary(from: data)
        let laps = summary.laps

        if laps.isEmpty, let elapsed = summary.sessionElapsedSeconds {
            let singleSeg = RecordedSegment(
                id: "fit-1",
                order: 1,
                kind: .run(1),
                title: "Session Total",
                specLabel: summary.totalDistanceMeters > 0 ? "\(Int(summary.totalDistanceMeters.rounded())) m" : "Activity",
                distanceMeters: Int(summary.totalDistanceMeters.rounded()),
                targetDuration: plan?.goalSeconds ?? elapsed,
                actualDuration: elapsed,
                averageHeartRate: summary.sessionAvgHeartRate
            )
            return RaceSession(
                title: title,
                date: Date(),
                division: division,
                format: .fullRace,
                source: .garminFITImport,
                targetDuration: plan?.goalSeconds ?? elapsed,
                segments: [singleSeg]
            )
        }

        // Map parsed laps to hybrid segments
        let mappedSegments: [RecordedSegment] = laps.enumerated().map { idx, lap in
            if let matchedPlanSeg = plan?.segments[safe: idx] {
                return RecordedSegment(
                    id: "fit-\(idx + 1)",
                    order: idx + 1,
                    kind: matchedPlanSeg.kind,
                    title: matchedPlanSeg.title,
                    specLabel: matchedPlanSeg.specLabel,
                    distanceMeters: lap.distanceMeters > 0 ? Int(lap.distanceMeters.rounded()) : matchedPlanSeg.distanceMeters,
                    targetDuration: matchedPlanSeg.targetDuration,
                    actualDuration: lap.elapsedSeconds,
                    averageHeartRate: lap.avgHeartRate,
                    maxHeartRate: lap.maxHeartRate
                )
            }

            let kind = inferKind(index: idx, totalCount: laps.count)
            let titleText: String
            let specText: String
            switch kind {
            case .run(let n):
                titleText = "Run \(n)"
                specText = lap.distanceMeters > 0 ? "\(Int(lap.distanceMeters.rounded())) m" : "1,000 m"
            case .roxzone(let n):
                titleText = "Roxzone \(n)"
                specText = "Transition"
            case .station(let st):
                titleText = st.displayName
                specText = division.stationSpec(for: st)
            }

            return RecordedSegment(
                id: "fit-\(idx + 1)",
                order: idx + 1,
                kind: kind,
                title: titleText,
                specLabel: specText,
                distanceMeters: Int(lap.distanceMeters.rounded()),
                targetDuration: lap.elapsedSeconds,
                actualDuration: lap.elapsedSeconds,
                averageHeartRate: lap.avgHeartRate,
                maxHeartRate: lap.maxHeartRate
            )
        }

        let detectedFormat: RaceFormat = mappedSegments.count >= 20 ? .fullRace : (mappedSegments.count >= 10 ? .halfSim : .compromisedIntervals)
        let targetTotal = plan?.goalSeconds ?? mappedSegments.reduce(0.0) { $0 + $1.targetDuration }

        return RaceSession(
            title: title,
            date: Date(),
            division: division,
            format: detectedFormat,
            source: .garminFITImport,
            targetDuration: targetTotal,
            segments: mappedSegments
        )
    }

    // MARK: - Private Decoders

    private static func decodeDataRecord(
        data: Data,
        cursor: inout Int,
        streamEnd: Int,
        definition: LocalDefinition,
        laps: inout [ParsedFITLap],
        sessionElapsed: inout TimeInterval?,
        sessionAvgHR: inout Int?,
        sessionDistance: inout Double
    ) throws {
        var elapsedSec: TimeInterval?
        var timerSec: TimeInterval?
        var distMeters: Double?
        var avgHR: Int?
        var maxHR: Int?

        for field in definition.fields {
            guard cursor + field.size <= streamEnd else {
                throw GarminFITError.truncatedRecordData
            }
            let offset = cursor
            cursor += field.size

            // Global msg 18 = session, Global msg 19 = lap
            if definition.globalMessageNumber == 18 || definition.globalMessageNumber == 19 {
                switch field.number {
                case 7 where field.size == 4:
                    let raw = readUInt32(data, offset: offset, bigEndian: definition.isBigEndian)
                    if raw != 0xFFFF_FFFF { elapsedSec = Double(raw) / 1000.0 }
                case 8 where field.size == 4:
                    let raw = readUInt32(data, offset: offset, bigEndian: definition.isBigEndian)
                    if raw != 0xFFFF_FFFF { timerSec = Double(raw) / 1000.0 }
                case 9 where field.size == 4:
                    let raw = readUInt32(data, offset: offset, bigEndian: definition.isBigEndian)
                    if raw != 0xFFFF_FFFF { distMeters = Double(raw) / 100.0 }
                case 15 where field.size == 1:
                    // In FIT lap: field 15 = avg_heart_rate (uint8); in session: field 16 = avg_heart_rate
                    if definition.globalMessageNumber == 19 {
                        let v = data[offset]
                        if v != 0xFF { avgHR = Int(v) }
                    }
                case 16 where field.size == 1:
                    let v = data[offset]
                    if v != 0xFF {
                        if definition.globalMessageNumber == 19 {
                            maxHR = Int(v)
                        } else {
                            avgHR = Int(v)
                        }
                    }
                case 17 where field.size == 1:
                    if definition.globalMessageNumber == 18 {
                        let v = data[offset]
                        if v != 0xFF { maxHR = Int(v) }
                    }
                default:
                    break
                }
            }
        }

        if definition.developerFieldBytes > 0 {
            guard cursor + definition.developerFieldBytes <= streamEnd else {
                throw GarminFITError.truncatedRecordData
            }
            cursor += definition.developerFieldBytes
        }

        if definition.globalMessageNumber == 19 {
            let elapsed = elapsedSec ?? timerSec ?? 0
            if elapsed > 0 {
                laps.append(
                    ParsedFITLap(
                        index: laps.count + 1,
                        elapsedSeconds: elapsed,
                        timerSeconds: timerSec ?? elapsed,
                        distanceMeters: distMeters ?? 0,
                        avgHeartRate: avgHR,
                        maxHeartRate: maxHR
                    )
                )
            }
        } else if definition.globalMessageNumber == 18 {
            if let elapsed = elapsedSec ?? timerSec {
                sessionElapsed = elapsed
            }
            if let hr = avgHR { sessionAvgHR = hr }
            if let dist = distMeters { sessionDistance = dist }
        }
    }

    private static func inferKind(index: Int, totalCount: Int) -> SegmentKind {
        if totalCount >= 22 {
            // 3-part cadence: Run -> Roxzone -> Station
            let group = index / 3
            let mod = index % 3
            let stationIndex = min(8, group + 1)
            switch mod {
            case 0: return .run(min(8, group + 1))
            case 1: return .roxzone(min(8, group + 1))
            default: return .station(HybridStation(rawValue: stationIndex) ?? .wallBalls)
            }
        }
        // Alternating Run -> Station
        let pair = index / 2
        if index % 2 == 0 {
            return .run(min(8, pair + 1))
        } else {
            return .station(HybridStation(rawValue: min(8, pair + 1)) ?? .wallBalls)
        }
    }

    private static func readUInt16(_ data: Data, offset: Int, bigEndian: Bool) -> UInt16 {
        let b0 = UInt16(data[offset])
        let b1 = UInt16(data[offset + 1])
        return bigEndian ? (b0 << 8) | b1 : (b1 << 8) | b0
    }

    private static func readUInt32(_ data: Data, offset: Int, bigEndian: Bool) -> UInt32 {
        let b0 = UInt32(data[offset])
        let b1 = UInt32(data[offset + 1])
        let b2 = UInt32(data[offset + 2])
        let b3 = UInt32(data[offset + 3])
        if bigEndian {
            return (b0 << 24) | (b1 << 16) | (b2 << 8) | b3
        } else {
            return (b3 << 24) | (b2 << 16) | (b1 << 8) | b0
        }
    }

    private static func readUInt32LE(_ data: Data, offset: Int) -> UInt32 {
        readUInt32(data, offset: offset, bigEndian: false)
    }
}

// MARK: - FIT File Exporter

public enum GarminFITWriter {
    /// Serializes a RaceSession into a valid Garmin .FIT binary containing Lap (19) and Session (18) records.
    public static func makeFITData(from session: RaceSession) -> Data {
        var payload = Data()

        // Local type 0 -> Definition for Lap (global mesg 19)
        // Fields: 7 total_elapsed_time (uint32,4,0x86), 8 total_timer_time (uint32,4,0x86),
        // 9 total_distance (uint32,4,0x86), 15 avg_heart_rate (uint8,1,0x02), 16 max_heart_rate (uint8,1,0x02)
        payload.append(contentsOf: [
            0x40,       // Definition message, local type 0
            0x00,       // Reserved
            0x00,       // Little-endian
            19, 0,      // Global message 19 (lap)
            5,          // 5 fields
            7, 4, 0x86,
            8, 4, 0x86,
            9, 4, 0x86,
            15, 1, 0x02,
            16, 1, 0x02
        ])

        for seg in session.segments {
            payload.append(0x00) // Data message local type 0
            let elapsedMs = UInt32(max(1, Int((seg.actualDuration * 1000.0).rounded())))
            let distCm = UInt32(max(0, seg.distanceMeters * 100))
            let avgHR = UInt8(min(254, max(0, seg.averageHeartRate ?? 0xFF)))
            let maxHR = UInt8(min(254, max(0, seg.maxHeartRate ?? 0xFF)))
            appendUInt32LE(&payload, elapsedMs)
            appendUInt32LE(&payload, elapsedMs)
            appendUInt32LE(&payload, distCm)
            payload.append(avgHR == 0 ? 0xFF : avgHR)
            payload.append(maxHR == 0 ? 0xFF : maxHR)
        }

        // Local type 1 -> Definition for Session (global mesg 18)
        // Fields: 7 total_elapsed_time (4), 8 total_timer_time (4), 9 total_distance (4), 16 avg_hr (1), 17 max_hr (1)
        payload.append(contentsOf: [
            0x41,       // Definition message, local type 1
            0x00,
            0x00,
            18, 0,      // Global message 18 (session)
            5,
            7, 4, 0x86,
            8, 4, 0x86,
            9, 4, 0x86,
            16, 1, 0x02,
            17, 1, 0x02
        ])

        payload.append(0x01) // Data message local type 1
        let totalMs = UInt32(max(1, Int((session.totalDuration * 1000.0).rounded())))
        let totalDistCm = UInt32(max(0, session.segments.reduce(0) { $0 + $1.distanceMeters } * 100))
        let sessAvgHR = UInt8(min(254, max(0, session.averageHeartRate ?? 0xFF)))
        let sessMaxHR = UInt8(min(254, max(0, session.segments.compactMap(\.maxHeartRate).max() ?? 0xFF)))
        appendUInt32LE(&payload, totalMs)
        appendUInt32LE(&payload, totalMs)
        appendUInt32LE(&payload, totalDistCm)
        payload.append(sessAvgHR == 0 ? 0xFF : sessAvgHR)
        payload.append(sessMaxHR == 0 ? 0xFF : sessMaxHR)

        // 14-byte FIT header
        var header = Data()
        header.append(14)           // Header size
        header.append(0x20)         // Protocol version 2.0
        appendUInt16LE(&header, 2140) // Profile version
        appendUInt32LE(&header, UInt32(payload.count))
        header.append(contentsOf: Array(".FIT".utf8))
        let headerCRC = fitCRC(header)
        appendUInt16LE(&header, headerCRC)

        var full = Data()
        full.append(header)
        full.append(payload)
        let fileCRC = fitCRC(full)
        appendUInt16LE(&full, fileCRC)
        return full
    }

    private static func appendUInt16LE(_ data: inout Data, _ value: UInt16) {
        data.append(UInt8(value & 0xFF))
        data.append(UInt8((value >> 8) & 0xFF))
    }

    private static func appendUInt32LE(_ data: inout Data, _ value: UInt32) {
        data.append(UInt8(value & 0xFF))
        data.append(UInt8((value >> 8) & 0xFF))
        data.append(UInt8((value >> 16) & 0xFF))
        data.append(UInt8((value >> 24) & 0xFF))
    }

    private static let crcTable: [UInt16] = [
        0x0000, 0xCC01, 0xD801, 0x1400, 0xF001, 0x3C00, 0x2800, 0xE401,
        0xA001, 0x6C00, 0x7800, 0xB401, 0x5000, 0x9C01, 0x8801, 0x4400
    ]

    private static func fitCRC(_ bytes: Data) -> UInt16 {
        var crc: UInt16 = 0
        for byte in bytes {
            var tmp = crcTable[Int(crc & 0x0F)]
            crc = (crc >> 4) & 0x0FFF
            crc ^= tmp ^ crcTable[Int(byte & 0x0F)]
            tmp = crcTable[Int(crc & 0x0F)]
            crc = (crc >> 4) & 0x0FFF
            crc ^= tmp ^ crcTable[Int((byte >> 4) & 0x0F)]
        }
        return crc
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
