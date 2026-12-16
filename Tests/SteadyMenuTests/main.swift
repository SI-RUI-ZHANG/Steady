import SteadyMenu

for first in ["en-US", "en-GB", "ja-JP", "ko-KR", "fr-CN", "de-TW", ""] {
    precondition(MenuText.resolve([first, "zh-Hans"]) == .english, first)
}
precondition(MenuText.resolve([]) == .english)
for tag in ["zh", "zh-CN", "zh-SG", "zh-Hans-HK", "zh-Hans-US"] {
    precondition(MenuText.resolve([tag, "en"]) == .simplified, tag)
}
for tag in ["zh-TW", "zh_HK", "zh-MO", "zh-Hant-CN", "zh-Hant-US"] {
    precondition(MenuText.resolve([tag, "en"]) == .traditional, tag)
}
for text in [MenuText.english, .simplified, .traditional] {
    precondition(text.warningIfNeeded(enabled: false) == nil)
    precondition(text.warningIfNeeded(enabled: true) == text.warning)
    precondition(text.warning.contains("AirDrop"))
}
print("PASS · 18 language cases and 6 warning states")
print("System selection:", MenuText.resolve().mode)
