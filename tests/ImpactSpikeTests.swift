import Foundation
@main struct ImpactSpikeTests {
    static func warm(_ rule: inout ImpactSpikeRule, from start: Double) {
        for tick in 0...60 { assert(rule.sample(x: 0, y: 0, z: 1, time: start + Double(tick) * 0.02) == nil) }
    }
    static func main() {
        var rule = ImpactSpikeRule()
        assert(rule.sample(x: 0, y: 0, z: 8, time: 0) == nil, "No alert from the first reading")
        rule.resetSampling(); warm(&rule, from: 1)
        assert(rule.sample(x: 0, y: 0, z: 7, time: 2.22) == 7)
        assert(rule.sample(x: 0, y: 0, z: 1, time: 2.24) == nil)
        assert(rule.sample(x: 0, y: 0, z: 8, time: 2.26) == nil, "Cooldown prevents repeated prompts")
        assert(rule.sample(x: .nan, y: 0, z: 8, time: 2.28) == nil)
        assert(rule.sample(x: 0, y: 0, z: .infinity, time: 2.28) == nil)
        assert(rule.sample(x: 0, y: 0, z: 8, time: .nan) == nil)
        assert(rule.sample(x: 0, y: 0, z: 1, time: 63.98) == nil)
        assert(rule.sample(x: 0, y: 0, z: 8, time: 64) == 8)
        rule.resetSampling(); warm(&rule, from: 65)
        assert(rule.sample(x: 0, y: 0, z: 7, time: 66.22) == nil, "Restarting sampling must not bypass cooldown")
        var gap = ImpactSpikeRule(); warm(&gap, from: 0)
        assert(gap.sample(x: 0, y: 0, z: 8, time: 10) == nil, "Do not infer a spike across missing readings")
        assert(gap.sample(x: 0, y: 0, z: 1, time: 10.02) == nil)
        assert(gap.sample(x: 0, y: 0, z: 8, time: 10.04) == 8)
        var slow = ImpactSpikeRule(); warm(&slow, from: 0)
        for tick in 1...10 { assert(slow.sample(x: 0, y: 0, z: 1 + Double(tick) * 0.5, time: 1.2 + Double(tick) * 0.02) == nil) }
        assert(slow.sample(x: 0, y: 0, z: 20, time: 1) == nil, "Ignore stale samples")
        print("PASS: experimental spike threshold, warm-up, cooldown, sample gaps, gradual movement, invalid data and stale callbacks")
    }
}
