import Foundation

// MARK: - Zero-Friction Voice & Natural Language Workout Logger

public struct ParsedQuickLog: Hashable, Codable, Sendable {
    public var rawTranscript: String
    public var title: String
    public var format: RaceFormat
    public var detectedStations: [HybridStation]
    public var runCount: Int
    public var runPaceSecPerKm: Double
    public var totalDurationSeconds: TimeInterval
    public var rpe: Int
    public var notes: String

    public init(
        rawTranscript: String,
        title: String,
        format: RaceFormat,
        detectedStations: [HybridStation],
        runCount: Int,
        runPaceSecPerKm: Double,
        totalDurationSeconds: TimeInterval,
        rpe: Int,
        notes: String
    ) {
        self.rawTranscript = rawTranscript
        self.title = title
        self.format = format
        self.detectedStations = detectedStations
        self.runCount = runCount
        self.runPaceSecPerKm = runPaceSecPerKm
        self.totalDurationSeconds = totalDurationSeconds
        self.rpe = rpe
        self.notes = notes
    }

    public var confidenceSummary: String {
        let stList = detectedStations.isEmpty
            ? "Erg / Hybrid Flow"
            : detectedStations.map(\.shortName).joined(separator: " + ")
        return "\(format.shortLabel) · \(runCount)× Run · \(stList) · RPE \(rpe)/10"
    }

    public func toRaceSession(profile: AthleteProfile, source: SessionSource = .manual) -> RaceSession {
        let effectiveRuns = max(1, min(8, runCount))
        let stations = detectedStations
        let roxEach = 22.0
        let totalRox = Double(stations.count) * roxEach
        let runTotal = Double(effectiveRuns) * runPaceSecPerKm
        let remainingStationTime: TimeInterval = stations.isEmpty
            ? 0
            : max(Double(stations.count) * 90.0, totalDurationSeconds - runTotal - totalRox)
        let eachStationTime = stations.isEmpty
            ? 0
            : remainingStationTime / Double(stations.count)
        let runDurationEach = stations.isEmpty && totalDurationSeconds > 0
            ? max(90.0, totalDurationSeconds / Double(effectiveRuns))
            : runPaceSecPerKm

        var segments: [RecordedSegment] = []
        var order = 1
        let stages = max(effectiveRuns, stations.count)
        for idx in 0..<stages {
            if idx < effectiveRuns {
                segments.append(
                    RecordedSegment(
                        id: "ql-r\(idx + 1)",
                        order: order,
                        kind: .run(idx + 1),
                        title: "Run \(idx + 1)",
                        specLabel: profile.useMetricUnits ? "1,000 m" : "0.62 mi",
                        distanceMeters: 1000,
                        targetDuration: profile.threshold10kPaceSecPerKm + 14,
                        actualDuration: runDurationEach
                    )
                )
                order += 1
            }
            if idx < stations.count {
                let st = stations[idx]
                segments.append(
                    RecordedSegment(
                        id: "ql-tz\(idx + 1)",
                        order: order,
                        kind: .roxzone(idx + 1),
                        title: "Roxzone \(idx + 1)",
                        specLabel: "Transition",
                        distanceMeters: 0,
                        targetDuration: 22,
                        actualDuration: roxEach
                    )
                )
                order += 1

                segments.append(
                    RecordedSegment(
                        id: "ql-s\(st.rawValue)",
                        order: order,
                        kind: .station(st),
                        title: st.displayName,
                        specLabel: profile.division.stationSpec(for: st, useMetric: profile.useMetricUnits),
                        distanceMeters: 0,
                        targetDuration: eachStationTime * 0.96,
                        actualDuration: eachStationTime
                    )
                )
                order += 1
            }
        }

        let targetSum = segments.reduce(0.0) { $0 + $1.targetDuration }
        return RaceSession(
            title: title,
            date: Date(),
            division: profile.division,
            format: format,
            source: source,
            targetDuration: targetSum,
            segments: segments,
            notes: notes.isEmpty ? rawTranscript : notes,
            rpe: rpe,
            category: .trainingBrick
        )
    }
}

public enum QuickLogNLPParser: Sendable {
    public static func parse(_ transcript: String, profile: AthleteProfile) -> ParsedQuickLog {
        let lower = transcript.lowercased()

        // 1. Stations detection using whole-word regex boundaries (avoids matching "skip", "throw", "double unders")
        var stations: [HybridStation] = []
        let mappings: [(HybridStation, [String])] = [
            (.skiErg, [#"ski\s?erg"#, #"skierg"#, #"concept2 ski"#, #"ski machine"#]),
            (.sledPush, [#"sled\s+push"#, #"push\s+sled"#, #"prowler"#]),
            (.sledPull, [#"sled\s+pull"#, #"pull\s+sled"#, #"rope\s+pull"#]),
            (.burpeeBroadJump, [#"burpee\s+broad"#, #"bbj"#, #"burpees?"#]),
            (.row, [#"row\s?erg"#, #"rowing"#, #"erg\s+row"#, #"row\s+\d"#, #"^\s*row\b"#]),
            (.farmersCarry, [#"farmers?\s+carry"#, #"farmers"#, #"kettlebell\s+carry"#]),
            (.sandbagLunges, [#"sandbag\s+lunges?"#, #"walking\s+lunges?"#, #"lunges?"#, #"sandbag"#]),
            (.wallBalls, [#"wall\s?balls?"#])
        ]
        for (station, patterns) in mappings where matchesAnyWordPattern(patterns, in: lower) {
            stations.append(station)
        }

        // 2. Detect format
        let format: RaceFormat
        if lower.contains("full sim") || lower.contains("full race") || stations.count >= 6 {
            format = .fullRace
        } else if lower.contains("half sim") || lower.contains("half") || stations.count == 4 {
            format = .halfSim
        } else if lower.contains("doubles") && !lower.contains("double under") {
            format = .doubles
        } else {
            format = .compromisedIntervals
        }

        // 3. Detect run count ("4x1k", "4 rounds", "8 runs") without matching rep sets like "3x20 wall balls"
        var runCount = format == .fullRace ? 8 : (format == .halfSim ? 4 : max(1, stations.count))
        if let roundMatch = firstIntMatch(
            in: lower,
            patterns: [
                #"(\d+)\s*[x×]\s*(?:1\s*k|1000\s*m|800\s*m|600\s*m|500\s*m|0\.\d+\s*mi)"#,
                #"(\d+)\s*(?:rounds?|runs?|laps?)\b"#
            ]
        ) {
            runCount = max(1, min(8, roundMatch))
        }

        // 4. Detect pace ("4:25", "4m25", "7:10/mi")
        var paceSecPerKm = profile.threshold10kPaceSecPerKm + 12
        if let pace = extractPaceSecPerKm(in: lower, defaultMetric: profile.useMetricUnits) {
            paceSecPerKm = pace
        }

        // 5. Detect total duration ("34 min", "34:10", "42m", "1:18:30", "1h 15m")
        let defaultDuration = Double(runCount) * paceSecPerKm + Double(stations.count) * 185.0
        let totalDuration = extractDurationSeconds(in: lower) ?? defaultDuration

        // 6. Detect RPE ("rpe 8", "rpe: 8/10", "effort 9/10")
        let rpe = max(3, min(10, firstIntMatch(in: lower, patterns: [#"rpe[:\s]*(?:of\s*)?(\d{1,2})"#, #"(\d{1,2})\s*/\s*10"#]) ?? 8))

        let title: String
        if stations.isEmpty {
            title = "\(runCount)× Hybrid Run Flow"
        } else if stations.count == 1 {
            title = "\(stations[0].shortName) Compromised Brick"
        } else if stations.count >= 2 && stations.count <= 3 {
            title = "\(stations.map(\.shortName).joined(separator: " + ")) Brick"
        } else {
            title = "\(format.shortLabel(useMetric: profile.useMetricUnits)) Training Session"
        }

        return ParsedQuickLog(
            rawTranscript: transcript,
            title: title,
            format: format,
            detectedStations: stations,
            runCount: runCount,
            runPaceSecPerKm: paceSecPerKm,
            totalDurationSeconds: totalDuration,
            rpe: rpe,
            notes: transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    private static func matchesAnyWordPattern(_ patterns: [String], in text: String) -> Bool {
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        for p in patterns {
            guard let regex = try? NSRegularExpression(pattern: "\\b(?:\(p))\\b", options: [.caseInsensitive]) else { continue }
            if regex.firstMatch(in: text, options: [], range: range) != nil {
                return true
            }
        }
        return false
    }

    private static func firstIntMatch(in text: String, patterns: [String]) -> Int? {
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { continue }
            let range = NSRange(text.startIndex..<text.endIndex, in: text)
            if let match = regex.firstMatch(in: text, options: [], range: range),
               match.numberOfRanges > 1,
               let r = Range(match.range(at: 1), in: text),
               let val = Int(text[r]) {
                return val
            }
        }
        return nil
    }

    private static func extractPaceSecPerKm(in text: String, defaultMetric: Bool) -> Double? {
        let pattern = #"(\d{1,2}):(\d{2})\s*(?:/\s*(km|k|mi|mile))?"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        for match in regex.matches(in: text, options: [], range: range) {
            guard let rMin = Range(match.range(at: 1), in: text),
                  let rSec = Range(match.range(at: 2), in: text),
                  let mins = Int(text[rMin]),
                  let secs = Int(text[rSec]),
                  secs < 60 else { continue }
            let rawSeconds = Double(mins * 60 + secs)
            // Paces sit cleanly in 2:30..10:30 per unit; longer strings like 34:10 or 1:18 are durations
            if rawSeconds >= 150 && rawSeconds <= 630 {
                var isMiles = !defaultMetric
                if match.numberOfRanges > 3, let rUnit = Range(match.range(at: 3), in: text) {
                    let unit = text[rUnit].lowercased()
                    isMiles = unit.hasPrefix("mi")
                }
                return isMiles ? (rawSeconds / 1.60934) : rawSeconds
            }
        }
        return nil
    }

    private static func extractDurationSeconds(in text: String) -> TimeInterval? {
        if let regex = try? NSRegularExpression(pattern: #"\b(\d{1,2}):(\d{2}):(\d{2})\b"#),
           let match = regex.firstMatch(in: text, options: [], range: NSRange(text.startIndex..<text.endIndex, in: text)),
           let rH = Range(match.range(at: 1), in: text),
           let rM = Range(match.range(at: 2), in: text),
           let rS = Range(match.range(at: 3), in: text),
           let h = Int(text[rH]), let m = Int(text[rM]), let s = Int(text[rS]) {
            return TimeInterval(h * 3600 + m * 60 + s)
        }
        if let regex = try? NSRegularExpression(pattern: #"(\d{1,2})\s*(?:h|hr|hours?)\s*(?:(\d{1,2})\s*(?:m|min|minutes?))?"#, options: [.caseInsensitive]) {
            let range = NSRange(text.startIndex..<text.endIndex, in: text)
            if let match = regex.firstMatch(in: text, options: [], range: range),
               let rHr = Range(match.range(at: 1), in: text),
               let hr = Int(text[rHr]) {
                var mins = 0
                if match.numberOfRanges > 2, let rMin = Range(match.range(at: 2), in: text) {
                    mins = Int(text[rMin]) ?? 0
                }
                return TimeInterval(hr * 3600 + mins * 60)
            }
        }
        if let mins = firstIntMatch(in: text, patterns: [#"(\d{1,3})\s*(?:min|minutes?)"#]) {
            return TimeInterval(mins * 60)
        }
        // Parse MM:SS standalone total workout durations >= 11:00 (e.g. "34:10")
        if let regex = try? NSRegularExpression(pattern: #"\b(\d{2}):(\d{2})\b"#) {
            let range = NSRange(text.startIndex..<text.endIndex, in: text)
            for match in regex.matches(in: text, options: [], range: range) {
                if let rM = Range(match.range(at: 1), in: text),
                   let rS = Range(match.range(at: 2), in: text),
                   let m = Int(text[rM]),
                   let s = Int(text[rS]),
                   m >= 11, s < 60 {
                    return TimeInterval(m * 60 + s)
                }
            }
        }
        let standardDistances: Set<Int> = [25, 50, 60, 75, 80, 100, 150, 200, 300, 400, 500, 600, 800, 1000]
        if let regex = try? NSRegularExpression(
            pattern: #"\b(\d{2,3})\s*m\b(?!\s*(?:sled|lunge|carry|burpee|row|ski|ball|walk|run|jog|of\b))"#,
            options: [.caseInsensitive]
        ) {
            let range = NSRange(text.startIndex..<text.endIndex, in: text)
            for match in regex.matches(in: text, options: [], range: range) {
                if let r = Range(match.range(at: 1), in: text),
                   let val = Int(text[r]),
                   !standardDistances.contains(val) {
                    return TimeInterval(val * 60)
                }
            }
        }
        return nil
    }
}
