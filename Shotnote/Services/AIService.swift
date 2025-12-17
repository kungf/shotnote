import Foundation
import NaturalLanguage

/// 基于 Apple NaturalLanguage 框架的本地 AI 服务，用于标题总结和标签提取。
/// 后续可扩展接入自定义 Core ML 模型以提升效果。
final class AIService {
    static let shared = AIService()

    private init() {}

    /// 从文本内容中智能生成标题
    /// - Parameter content: 笔记正文内容
    /// - Returns: 生成的标题（如果无法生成则返回 nil，由调用方决定默认值）
    func generateTitle(from content: String) -> String? {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return nil }

        // 策略1: 如果第一行看起来像标题（较短且不含句号），直接使用
        let lines = trimmed.components(separatedBy: .newlines)
        if let firstLine = lines.first?.trimmingCharacters(in: .whitespaces),
           firstLine.count <= 60,
           !firstLine.contains("。"),
           !firstLine.contains(".") {
            return firstLine
        }

        // 策略2: 使用关键词提取，组合成简短标题
        let keywords = extractKeywords(from: trimmed, maxCount: 3)
        if keywords.count >= 2 {
            return keywords.prefix(2).joined(separator: " · ")
        } else if let first = keywords.first {
            return first
        }

        // 策略3: 取前 40 个字符作为标题
        let firstSentence = trimmed.prefix(40).trimmingCharacters(in: .whitespaces)
        return firstSentence.isEmpty ? nil : firstSentence
    }

    /// 从文本内容中提取标签关键词
    /// - Parameters:
    ///   - content: 笔记正文内容
    ///   - maxCount: 最多返回的标签数量（默认 5）
    /// - Returns: 提取出的标签名称数组
    func extractTags(from content: String, maxCount: Int = 5) -> [String] {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return [] }

        var tags: [String] = []

        // 使用 NLTagger 提取关键词
        let tagger = NLTagger(tagSchemes: [.lexicalClass, .nameType])
        tagger.string = trimmed
        tagger.setLanguage(NLLanguage.simplifiedChinese, range: trimmed.startIndex..<trimmed.endIndex)

        var keywords: [String] = []
        tagger.enumerateTags(in: trimmed.startIndex..<trimmed.endIndex,
                            unit: .word,
                            scheme: .lexicalClass) { tag, tokenRange in
            guard let tag = tag else { return true }
            
            // 提取名词、专有名词等作为关键词
            if tag == .noun || tag == .adjective {
                let word = String(trimmed[tokenRange]).lowercased()
                // 过滤掉太短或太常见的词
                if word.count >= 2 && word.count <= 10,
                   !isCommonWord(word) {
                    keywords.append(word)
                }
            }
            return true
        }

        // 去重并限制数量
        let uniqueKeywords = Array(Set(keywords)).prefix(maxCount)
        tags.append(contentsOf: uniqueKeywords)

        // 如果关键词不够，尝试从内容中提取一些明显的标签模式
        if tags.count < maxCount {
            let additionalTags = extractPatternTags(from: trimmed, existing: tags, maxCount: maxCount - tags.count)
            tags.append(contentsOf: additionalTags)
        }

        return Array(tags.prefix(maxCount))
    }

    // MARK: - Private Helpers

    private func extractKeywords(from text: String, maxCount: Int) -> [String] {
        let tagger = NLTagger(tagSchemes: [.lexicalClass])
        tagger.string = text
        tagger.setLanguage(NLLanguage.simplifiedChinese, range: text.startIndex..<text.endIndex)

        var keywords: [String] = []
        tagger.enumerateTags(in: text.startIndex..<text.endIndex,
                            unit: .word,
                            scheme: .lexicalClass) { tag, tokenRange in
            guard let tag = tag, tag == .noun else { return true }
            let word = String(text[tokenRange])
            if word.count >= 2 && word.count <= 15 {
                keywords.append(word)
            }
            return true
        }

        return Array(keywords.prefix(maxCount))
    }

    private func isCommonWord(_ word: String) -> Bool {
        let commonWords = ["的", "是", "在", "有", "和", "就", "不", "人", "都", "一", "一个", "这个", "那个",
                          "the", "is", "a", "an", "and", "or", "but", "in", "on", "at", "to", "for"]
        return commonWords.contains(word.lowercased())
    }

    private func extractPatternTags(from text: String, existing: [String], maxCount: Int) -> [String] {
        var tags: [String] = []

        // 提取 URL 中的域名作为标签
        let urlPattern = #"https?://([^/\s]+)"#
        if let regex = try? NSRegularExpression(pattern: urlPattern, options: []),
           let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let domainRange = Range(match.range(at: 1), in: text) {
            let domain = String(text[domainRange])
            let domainName = domain.components(separatedBy: ".").first ?? domain
            if !existing.contains(domainName) {
                tags.append(domainName)
            }
        }

        // 提取命令相关的关键词
        if text.contains("sudo") || text.contains("命令") || text.contains("command") {
            if !existing.contains("命令") {
                tags.append("命令")
            }
        }

        // 提取代码相关的关键词
        if text.contains("```") || text.contains("function") || text.contains("class") {
            if !existing.contains("代码") {
                tags.append("代码")
            }
        }

        return Array(tags.prefix(maxCount))
    }
}

// MARK: - Core ML 扩展接口（预留）

extension AIService {
    /// 预留接口：使用自定义 Core ML 模型生成标题
    /// 当用户添加自己的 .mlmodel 文件后，可以在这里加载并推理
    func generateTitleWithCoreML(from content: String) async throws -> String? {
        // TODO: 加载 Core ML 模型并执行推理
        // 示例代码结构：
        // let model = try MyTextSummarizationModel(configuration: MLModelConfiguration())
        // let input = MyTextSummarizationModelInput(text: content)
        // let output = try model.prediction(from: input)
        // return output.title
        
        // 目前回退到基于规则的方法
        return generateTitle(from: content)
    }

    /// 预留接口：使用自定义 Core ML 模型提取标签
    func extractTagsWithCoreML(from content: String, maxCount: Int = 5) async throws -> [String] {
        // TODO: 加载 Core ML 模型并执行推理
        // 目前回退到基于规则的方法
        return extractTags(from: content, maxCount: maxCount)
    }
}

