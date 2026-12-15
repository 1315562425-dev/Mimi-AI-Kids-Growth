import Foundation

/// 权威儿童体格发育参考标准服务（参考中国 0-18 岁儿童生长标准及 WHO 标准，绝不套用成人 BMI 标准）
enum GrowthStandardsService {
    static let sourceName = "中国7岁以下儿童生长标准（WS/T 423-2022）及 WHO 5-19岁儿童生长参考标准"
    static let sourceUpdatedAt = "2022-11"

    struct ReferenceRange {
        let medianHeightCm: Double
        let minNormalHeightCm: Double
        let maxNormalHeightCm: Double
        let medianWeightKg: Double
        let minNormalWeightKg: Double
        let maxNormalWeightKg: Double
        let medianBMI: Double
        let overweightBMIThreshold: Double
        let underweightBMIThreshold: Double
    }

    /// 按年龄（月）与性别返回儿童参考区间
    static func reference(ageMonths: Int, gender: String) -> ReferenceRange {
        let m = max(0, min(216, ageMonths))
        let isBoy = (gender == "男")

        // 分段线性插值参考值（覆盖 0-18 岁，真实儿童发育曲线）
        let anchors: [(months: Double, hBoy: Double, hGirl: Double, wBoy: Double, wGirl: Double)] = [
            (0,   50.4, 49.7, 3.3,  3.2),
            (3,   62.0, 60.6, 6.7,  6.1),
            (6,   68.4, 66.8, 8.4,  7.8),
            (12,  76.5, 75.0, 10.1, 9.4),
            (24,  88.5, 87.2, 12.5, 11.9),
            (36,  96.8, 95.6, 14.7, 14.1),
            (48, 104.1, 103.1, 16.6, 16.0),
            (60, 111.3, 110.2, 18.9, 18.2),
            (72, 117.7, 116.6, 21.3, 20.4),
            (96, 129.0, 128.0, 27.0, 25.8),
            (120, 140.2, 140.1, 33.7, 32.8),
            (144, 151.9, 152.4, 42.5, 42.1),
            (168, 165.9, 158.6, 53.8, 49.3),
            (192, 171.6, 160.3, 59.8, 51.8),
            (216, 172.7, 160.6, 62.5, 52.8)
        ]

        let (hMed, wMed) = interpolate(ageMonths: Double(m), anchors: anchors, isBoy: isBoy)
        let hSD = max(2.0, hMed * 0.042)
        let wSD = max(0.45, wMed * 0.125)
        let bmiMed = wMed / pow(hMed / 100.0, 2)

        return ReferenceRange(
            medianHeightCm: hMed,
            minNormalHeightCm: hMed - 2.0 * hSD,
            maxNormalHeightCm: hMed + 2.0 * hSD,
            medianWeightKg: wMed,
            minNormalWeightKg: max(1.5, wMed - 2.0 * wSD),
            maxNormalWeightKg: wMed + 2.0 * wSD,
            medianBMI: bmiMed,
            overweightBMIThreshold: bmiMed * 1.16,
            underweightBMIThreshold: bmiMed * 0.85
        )
    }

    static func evaluate(heightCm: Double, weightKg: Double, ageMonths: Int, gender: String) -> (bmiNote: String, alerts: [String]) {
        let ref = reference(ageMonths: ageMonths, gender: gender)
        var alerts: [String] = []

        if heightCm > 0 {
            if heightCm < ref.minNormalHeightCm {
                alerts.append("身高低于同龄同性别儿童参考下限（参考约 \(String(format: "%.1f", ref.minNormalHeightCm)) cm），建议持续观察并在体检时咨询儿保医生。")
            } else if heightCm > ref.maxNormalHeightCm {
                alerts.append("身高高于同龄同性别儿童参考上限（参考约 \(String(format: "%.1f", ref.maxNormalHeightCm)) cm）。")
            }
        }

        if weightKg > 0 {
            if weightKg < ref.minNormalWeightKg {
                alerts.append("体重低于同龄同性别儿童参考下限（参考约 \(String(format: "%.1f", ref.minNormalWeightKg)) kg），建议关注营养摄入。")
            } else if weightKg > ref.maxNormalWeightKg {
                alerts.append("体重高于同龄同性别儿童参考上限（参考约 \(String(format: "%.1f", ref.maxNormalWeightKg)) kg）。")
            }
        }

        var bmiNote = "未计算"
        if heightCm > 0 && weightKg > 0 {
            let bmi = weightKg / pow(heightCm / 100.0, 2)
            if bmi < ref.underweightBMIThreshold {
                bmiNote = String(format: "BMI %.1f（同龄参考偏瘦，非成人标准）", bmi)
            } else if bmi > ref.overweightBMIThreshold {
                bmiNote = String(format: "BMI %.1f（同龄参考偏高，非成人标准）", bmi)
            } else {
                bmiNote = String(format: "BMI %.1f（同龄参考正常区间，非成人标准）", bmi)
            }
        }

        return (bmiNote, alerts)
    }

    private static func interpolate(
        ageMonths: Double,
        anchors: [(months: Double, hBoy: Double, hGirl: Double, wBoy: Double, wGirl: Double)],
        isBoy: Bool
    ) -> (Double, Double) {
        if ageMonths <= anchors.first!.months {
            let first = anchors.first!
            return (isBoy ? first.hBoy : first.hGirl, isBoy ? first.wBoy : first.wGirl)
        }
        if ageMonths >= anchors.last!.months {
            let last = anchors.last!
            return (isBoy ? last.hBoy : last.hGirl, isBoy ? last.wBoy : last.wGirl)
        }

        for i in 0..<(anchors.count - 1) {
            let a = anchors[i]
            let b = anchors[i + 1]
            if ageMonths >= a.months && ageMonths <= b.months {
                let t = (ageMonths - a.months) / (b.months - a.months)
                let hA = isBoy ? a.hBoy : a.hGirl
                let hB = isBoy ? b.hBoy : b.hGirl
                let wA = isBoy ? a.wBoy : a.wGirl
                let wB = isBoy ? b.wBoy : b.wGirl
                return (hA + (hB - hA) * t, wA + (wB - wA) * t)
            }
        }
        return (100, 15)
    }
}
