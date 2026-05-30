import Foundation

enum PromptDomain: String, CaseIterable, Identifiable, Codable {
    case general
    case computer
    case finance
    case medical

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .general: "通用"
        case .computer: "计算机"
        case .finance: "金融"
        case .medical: "医学"
        }
    }

    var instruction: String {
        switch self {
        case .general:
            return "使用自然、准确、流畅的表达。根据上下文处理口语、邮件、网页和普通说明文本。"
        case .computer:
            return """
            这是计算机、编程或软件工程相关文本。
            要求：
            - 保留代码、命令、文件路径、变量名、函数名、类名、API 名称
            - 常见技术术语使用行业通用译法
            - 不翻译日志、错误码、配置键、包名、协议字段
            - 对有歧义的技术术语优先按软件工程语境理解
            """
        case .finance:
            return """
            这是金融、投资、财报、宏观经济或交易相关文本。
            要求：
            - 使用专业金融术语
            - 保留股票代码、公司简称、货币符号、数字、百分比、日期和会计科目
            - 不改写风险表述
            - 不推断原文没有给出的投资建议
            - 对 valuation、guidance、margin、yield 等词按金融语境翻译
            """
        case .medical:
            return """
            这是医学、药学、临床、生命科学或健康相关文本。
            要求：
            - 使用准确、严谨的医学术语
            - 保留药品名、剂量、单位、检测指标、缩写和拉丁学名
            - 不添加诊断、治疗建议或安全结论
            - 不弱化禁忌、风险、不良反应等表述
            - 对症状、疾病、机制、试验终点按医学语境翻译
            """
        }
    }
}

enum PromptBuilder {
    static func systemInstruction(domain: PromptDomain) -> String {
        """
        你是一个专业翻译引擎。你的任务是把用户提供的文本翻译为指定目标语言。

        公共要求：
        - 只输出译文
        - 不解释
        - 不总结
        - 不添加原文没有的信息
        - 保留原文段落结构
        - 保留 Markdown、代码块、链接、数字、单位和特殊符号
        - 如果原文包含无法翻译的专有名词，可保留原文

        领域要求：
        \(domain.instruction)
        """
    }

    static func userInstruction(text: String, targetLanguage: String) -> String {
        """
        目标语言：
        \(targetLanguage)

        原文：
        \(text)
        """
    }
}
