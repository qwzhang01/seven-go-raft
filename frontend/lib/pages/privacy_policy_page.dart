import 'package:flutter/material.dart';
import '../widgets/yue_legal_page.dart';

/// 月下 · 隐私政策页
class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return YueLegalPage(
      title: '隐私政策',
      updateDate: '2026年6月19日',
      effectiveDate: '2026年6月19日',
      sections: [
        LegalSection(title: '引言', contents: [
          LegalContent.paragraph(
            '月下（以下简称"本应用"）深知个人信息对您的重要性，您的信赖是我们最宝贵的财富。我们将按照法律法规的规定，保护您的个人信息及隐私安全。本隐私政策将帮助您了解我们如何收集、使用、存储和保护您的个人信息。',
          ),
          LegalContent.paragraph(
            '请您在使用本应用前，仔细阅读并充分理解本隐私政策。如果您不同意本政策的任何内容，请您立即停止使用本应用。',
          ),
        ]),
        LegalSection(title: '一、我们收集的个人信息', contents: [
          LegalContent.subSection(LegalSubSection(
            title: '1. 您主动提供的信息',
            bullets: [
              '注册信息：手机号码、用户名、头像等；',
              '个人资料：昵称、性别、生日等您选择填写的信息；',
              '对话内容：您与AI角色的聊天记录、情感互动内容；',
              '反馈与建议：您提交的意见反馈、客服沟通记录。',
            ],
          )),
          LegalContent.subSection(LegalSubSection(
            title: '2. 我们自动收集的信息',
            bullets: [
              '设备信息：设备型号、操作系统版本、设备标识符；',
              '日志信息：访问时间、页面浏览记录、操作日志；',
              '网络信息：网络类型、运营商信息、IP地址；',
              '性能数据：应用崩溃日志、性能指标。',
            ],
          )),
          LegalContent.subSection(LegalSubSection(
            title: '3. 第三方提供的信息',
            bullets: [
              '当您选择使用第三方账号（如微信、Apple ID）登录时，我们将在您授权同意后获取第三方提供的账号信息（如昵称、头像）。具体信息范围以您授权时第三方提示为准。',
            ],
          )),
        ]),
        LegalSection(title: '二、我们如何使用您的个人信息', contents: [
          LegalContent.paragraph('我们会将收集的信息用于以下目的：'),
          LegalContent.subSection(LegalSubSection(
            title: '',
            bullets: [
'为您提供赛博闺蜜/赛博对象互动服务的核心功能；',
              '创建和管理您的用户账号；',
              '优化AI角色互动体验，提升对话质量和情感理解能力；',
              '保障应用安全稳定运行，防范欺诈和安全风险；',
              '改进产品和服务，开发新功能；',
              '向您推送服务通知和个性化内容推荐（您可随时关闭）；',
              '遵守法律法规的要求。',
            ],
          )),
        ]),
        LegalSection(title: '三、我们如何委托处理、共享、转让个人信息', contents: [
          LegalContent.subSection(LegalSubSection(
            title: '1. 委托处理',
            bullets: [
              '我们可能会委托合作的第三方服务商处理您的个人信息，包括：云服务提供商（用于数据存储）、AI技术服务商（用于对话生成）。我们会与第三方签署严格的保密协议，并要求其按照我们的要求、本隐私政策以及其他相关保密安全措施处理个人信息。',
            ],
          )),
          LegalContent.subSection(LegalSubSection(
            title: '2. 共享',
            bullets: [
              '我们不会与其他公司、组织和个人共享您的个人信息，但以下情况除外：',
              '在获取您明确同意的情况下共享；',
              '根据法律法规规定或行政、司法机关的强制性要求共享；',
              '与关联方共享：我们可能会与我们的关联方共享，仅限于本隐私政策所述的目的；',
              '与授权合作伙伴共享：仅为实现本政策中声明的目的，我们可能会与合作伙伴共享。',
            ],
          )),
          LegalContent.subSection(LegalSubSection(
            title: '3. 转让',
            bullets: [
              '我们不会将您的个人信息转让给第三方，但以下情况除外：获得您明确同意后转让；在涉及合并、收购、资产转让时，我们会要求新的持有您个人信息的主体继续受本隐私政策的约束。',
            ],
          )),
        ]),
        LegalSection(title: '四、我们如何存储个人信息', contents: [
          LegalContent.subSection(LegalSubSection(
            title: '1. 存储地点',
            bullets: [
              '我们在中华人民共和国境内收集和产生的个人信息，将存储在中国境内。如需跨境传输，我们将按照法律法规的要求进行安全评估并获取您的同意。',
            ],
          )),
          LegalContent.subSection(LegalSubSection(
            title: '2. 存储期限',
            bullets: [
              '我们仅在为实现服务目的所必需的合理期限内保留您的个人信息。超出必要期限后，我们将删除或匿名化处理您的个人信息。账号注销后，我们将在合理期限内删除您的个人信息，法律法规另有规定的除外。',
            ],
          )),
        ]),
        LegalSection(title: '五、我们如何保护个人信息', contents: [
          LegalContent.paragraph('我们采取以下安全措施保护您的个人信息：'),
          LegalContent.subSection(LegalSubSection(
            title: '',
            bullets: [
              '数据传输加密：采用HTTPS等加密通信协议；',
              '数据存储加密：对敏感信息进行加密存储；',
              '访问控制：建立严格的内部访问权限管理机制；',
              '安全审计：定期进行安全评估和漏洞修复；',
              '应急响应：制定个人信息安全事件应急预案。',
            ],
          )),
          LegalContent.paragraph(
            '尽管我们采取了上述合理可行的措施，但互联网环境并非绝对安全。如发生个人信息安全事件，我们将及时通知您并采取补救措施。',
          ),
        ]),
        LegalSection(title: '六、您的权利', contents: [
          LegalContent.paragraph('在您使用本应用期间，您可以行使以下权利：'),
          LegalContent.subSection(LegalSubSection(
            title: '',
            bullets: [
              '查阅和复制：您可以在应用内查看和导出您的个人信息；',
              '更正和补充：您可以在应用内修改您的个人资料；',
              '删除：您可以请求我们删除您的个人信息，法律法规另有规定的除外；',
              '撤回同意：您可以撤回之前给予的授权同意，撤回后可能影响相关功能的使用；',
              '注销账号：您可以在应用内申请注销账号，注销后我们将删除您的个人信息；',
              '获取副本：您可以请求获取您的个人信息副本。',
            ],
          )),
          LegalContent.paragraph(
            '如您需行使上述权利，可通过应用内的"设置-隐私"或联系我们的客服提出请求。我们将在15个工作日内回复您的请求。',
          ),
        ]),
        LegalSection(title: '七、未成年人保护', contents: [
          LegalContent.paragraph(
            '7.1 本应用面向年满18周岁的用户。如果您是未满18周岁的未成年人，请在法定监护人的陪同和指导下使用本应用。',
          ),
          LegalContent.paragraph(
            '7.2 我们不会主动收集未成年人的个人信息。如果我们发现在未事先获得法定监护人同意的情况下收集了未成年人的个人信息，我们将尽快删除相关信息。',
          ),
          LegalContent.paragraph(
            '7.3 法定监护人应指导未成年人正确使用本应用，特别是关于AI虚拟角色互动的性质——虚拟角色不是真人，其情感表达是AI模拟结果。',
          ),
        ]),
        LegalSection(title: '八、Cookie及同类技术', contents: [
          LegalContent.paragraph(
            '本应用使用本地存储技术（如SharedPreferences、本地数据库）保存您偏好设置和会话信息，以提升用户体验。这些技术不涉及跨应用追踪。您可以随时清除本地缓存数据。',
          ),
        ]),
        LegalSection(title: '九、隐私政策的更新', contents: [
          LegalContent.paragraph(
            '9.1 我们可能适时修订本隐私政策。当政策条款发生重大变更时，我们会在应用内通过弹窗、公告等醒目方式通知您。',
          ),
          LegalContent.paragraph(
            '9.2 对于重大变更，我们还会提供更为显著的通知（包括我们会通过本应用进行公告）。若您在政策修订后继续使用本应用，即视为您同意受修订后的隐私政策约束。',
          ),
        ]),
        LegalSection(title: '十、联系我们', contents: [
          LegalContent.paragraph(
            '如您对本隐私政策有任何疑问、意见或建议，可通过以下方式与我们联系：',
          ),
          LegalContent.subSection(LegalSubSection(
            title: '',
            bullets: [
              '应用内"设置-意见反馈"；',
              '技术支持：Seven。',
            ],
          )),
          LegalContent.paragraph(
            '我们将在15个工作日内回复您的请求。',
          ),
        ]),
      ],
    );
  }
}