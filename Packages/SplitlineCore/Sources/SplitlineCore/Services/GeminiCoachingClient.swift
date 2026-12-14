import Foundation

/// Optional Gemini API enrichment client.
/// Never required for core functionality; seamlessly falls back to local DebriefEngine.
public enum GeminiCoachingClient {
    private struct GeminiRequest: Encodable {
        struct Content: Encodable {
            struct Part: Encodable { let text: String }
            let parts: [Part]
        }
        struct GenerationConfig: Encodable {
            let responseMimeType: String
            let temperature: Double
        }
        let contents: [Content]
        let generationConfig: GenerationConfig
    }

    private struct GeminiResponse: Decodable {
        struct Candidate: Decodable {
            struct Content: Decodable {
                struct Part: Decodable { let text: String? }
                let parts: [Part]
            }
            let content: Content
        }
        let candidates: [Candidate]?
    }

    private struct InsightPayload: Decodable {
        let insights: [DebriefInsight]
    }

    public static func analyzeSession(
        _ session: RaceSession,
        apiKey: String,
        useMetricUnits: Bool = true
    ) async -> [DebriefInsight] {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            return DebriefEngine.analyze(session: session, useMetricUnits: useMetricUnits)
        }

        let drift = PacingEngine.analyzeDrift(session: session)
        let compactSplits = session.segments.map { seg in
            "\(seg.kind.code)(\(seg.title)): actual \(Int(seg.actualDuration))s vs target \(Int(seg.targetDuration))s, avgHR \(seg.averageHeartRate ?? 0)"
        }.joined(separator: "; ")

        let unit = useMetricUnits ? "s/km" : "s/mi"
        let factor = useMetricUnits ? 1.0 : 1.60934
        let prompt = """
        You are a concise, clinical hybrid endurance performance analyst. Output strict JSON matching:
        {"insights":[{"id":"1","category":"TRANSITION|COMPROMISED RUN|PACING & STATIONS","headline":"<= 10 words","metricCallout":"short numeric metric","actionPrescription":"1 concrete training adjustment <= 28 words"}]}
        Provide exactly 3 items. Avoid fluff, emojis, or motivational cliches. Cite exact numbers. Use \(useMetricUnits ? "metric" : "imperial") units.
        Session: \(session.title) (\(session.division.displayName), \(session.format.displayName))
        Total: \(SplitlineFormatters.formatClock(session.totalDuration)) vs target \(SplitlineFormatters.formatClock(session.targetDuration))
        Run1: \(SplitlineFormatters.formatPace(drift.run1PaceSecPerKm, useMetric: useMetricUnits)), Avg Compromised Drift: +\(Int((drift.averageDriftSecPerKm * factor).rounded()))\(unit), Worst Trigger: \(drift.worstTriggerStation?.displayName ?? "None"), Roxzone Total: \(Int(drift.totalRoxzoneSeconds))s
        Splits: \(compactSplits)
        """

        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent") else {
            return DebriefEngine.analyze(session: session, useMetricUnits: useMetricUnits)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 12
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(trimmedKey, forHTTPHeaderField: "x-goog-api-key")

        let body = GeminiRequest(
            contents: [.init(parts: [.init(text: prompt)])],
            generationConfig: .init(responseMimeType: "application/json", temperature: 0.2)
        )

        do {
            request.httpBody = try JSONEncoder().encode(body)
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                return DebriefEngine.analyze(session: session, useMetricUnits: useMetricUnits)
            }
            let decoded = try JSONDecoder().decode(GeminiResponse.self, from: data)
            guard let jsonText = decoded.candidates?.first?.content.parts.first?.text,
                  let payloadData = jsonText.data(using: .utf8) else {
                return DebriefEngine.analyze(session: session, useMetricUnits: useMetricUnits)
            }
            let insights = try JSONDecoder().decode(InsightPayload.self, from: payloadData).insights
            return insights.count == 3 ? insights : DebriefEngine.analyze(session: session, useMetricUnits: useMetricUnits)
        } catch {
            return DebriefEngine.analyze(session: session, useMetricUnits: useMetricUnits)
        }
    }
}
