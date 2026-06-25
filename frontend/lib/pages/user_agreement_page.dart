import 'package:flutter/material.dart';
import '../widgets/yue_legal_page.dart';

/// 月下 · 用户协议页
class UserAgreementPage extends StatelessWidget {
  const UserAgreementPage({super.key});

  @override
  Widget build(BuildContext context) {
    return YueLegalPage(
      title: '用户协议',
      updateDate: '2026年6月19日',
      effectiveDate: '2026年6月19日',
      sections: [
        LegalSection(title: '一、总则', contents: [
          LegalContent.paragraph(
            '1.1 欢迎您使用月下（以下简称"本应用"）。本协议是您与月下运营方（以下简称"我们"）之间关于使用本应用所订立的协议。请您仔细阅读本协议，在确认充分理解并同意后再开始使用。',
          ),
          LegalContent.paragraph(
            '1.2 您一旦注册、登录、使用本应用服务，即视为您已阅读并同意本协议的约束。如果您不同意本协议的任何内容，请立即停止使用本应用。',
          ),
          LegalContent.paragraph(
            '1.3 我们有权根据法律法规变化及业务发展需要，对本协议进行修订。修订后的协议将在本应用内公示，若您继续使用本应用，即视为同意修订后的协议。',
          ),
        ]),
        LegalSection(title: '二、服务内容', contents: [
          LegalContent.paragraph(
'2.1 月下是一款赛博闺蜜/赛博对象互动应用，提供虚拟角色互动、情感对话、场景体验等服务（以下简称"本服务"）。具体服务内容以我们实际提供的为准。',
          ),
          LegalContent.paragraph(
            '2.2 本应用中的虚拟角色均由人工智能技术生成，其言论、行为和情感表达均为AI模拟结果，不代表真实人物的观点或立场。虚拟角色不具有独立的法律人格。',
          ),
          LegalContent.paragraph(
            '2.3 我们有权根据业务规划，随时变更、中断或终止部分或全部服务，并将尽可能提前通知您。',
          ),
        ]),
        LegalSection(title: '三、用户账号', contents: [
          LegalContent.paragraph(
            '3.1 您需注册账号方可使用本应用的部分功能。注册时，您应提供真实、准确、完整的个人信息，并在信息变更时及时更新。',
          ),
          LegalContent.paragraph(
            '3.2 您应妥善保管账号和密码，因您的原因导致账号被盗用、密码泄露等，由您自行承担相应责任。',
          ),
          LegalContent.paragraph(
            '3.3 您不得将账号转让、出借给他人使用。如发现未经授权使用您账号的情况，请立即通知我们。',
          ),
        ]),
        LegalSection(title: '四、用户行为规范', contents: [
          LegalContent.paragraph(
            '4.1 您在使用本应用时，应遵守中华人民共和国相关法律法规，不得利用本应用从事任何违法违规活动。',
          ),
          LegalContent.paragraph('4.2 您不得实施以下行为：'),
          LegalContent.subSection(LegalSubSection(
            title: '',
            bullets: [
              '发布、传播违反法律法规或公序良俗的内容；',
              '发布、传播侮辱、诽谤、恐吓、骚扰他人的内容；',
              '冒充他人或虚构身份；',
              '利用技术手段干扰、破坏本应用的正常运行；',
              '批量注册账号、恶意刷量或进行其他作弊行为；',
              '对本应用进行反向工程、反编译、反汇编等操作；',
              '其他损害我们或其他用户合法权益的行为。',
            ],
          )),
          LegalContent.paragraph(
'4.3 您理解并同意，本应用中的AI角色互动仅供赛博关系和娱乐目的——您的赛博闺蜜/对象陪你一起勇闯天涯，不应作为专业心理咨询、医疗建议或法律意见的替代。',
          ),
        ]),
        LegalSection(title: '五、知识产权', contents: [
          LegalContent.paragraph(
            '5.1 本应用的所有内容，包括但不限于文字、图片、音频、视频、软件、界面设计、版面编排等，其知识产权均归我们或相关权利人所有，但法律另有规定的除外。',
          ),
          LegalContent.paragraph(
            '5.2 未经我们书面许可，您不得以任何方式复制、传播、展示、修改、出版或以其他方式使用上述内容。',
          ),
          LegalContent.paragraph(
            '5.3 您在本应用中创建的对话内容，您保留其著作权。但您授予我们免费的、非独占的、全球性的使用许可，用于改善服务质量和用户体验。',
          ),
        ]),
        LegalSection(title: '六、免责声明', contents: [
          LegalContent.paragraph(
            '6.1 本应用中的AI生成内容仅供参考和娱乐，我们不对其准确性、完整性、可靠性作出保证。您应根据自身情况独立判断，并自行承担使用风险。',
          ),
          LegalContent.paragraph(
            '6.2 因不可抗力、网络故障、系统维护等原因导致服务中断或数据丢失，我们不承担赔偿责任，但将尽合理努力减少您的损失。',
          ),
          LegalContent.paragraph(
            '6.3 您与虚拟角色之间的互动不构成任何现实中的法律关系，虚拟角色的言论不代表我们的立场或承诺。',
          ),
        ]),
        LegalSection(title: '七、协议变更与终止', contents: [
          LegalContent.paragraph(
            '7.1 我们有权根据需要修改本协议条款，修改后的协议将在应用内公示。如您在协议修改后继续使用本应用，即视为同意修改后的协议。',
          ),
          LegalContent.paragraph(
            '7.2 您有权随时终止使用本应用并注销账号。注销后，我们将在合理期限内删除您的个人信息，法律法规另有规定的除外。',
          ),
          LegalContent.paragraph(
            '7.3 如您严重违反本协议，我们有权暂停或终止向您提供服务，并有权追究相关法律责任。',
          ),
        ]),
        LegalSection(title: '八、其他', contents: [
          LegalContent.paragraph(
            '8.1 本协议的订立、效力、解释、履行及争议解决均适用中华人民共和国法律。',
          ),
          LegalContent.paragraph(
            '8.2 因本协议引起的争议，双方应友好协商解决；协商不成的，任何一方均可向我们所在地有管辖权的人民法院提起诉讼。',
          ),
          LegalContent.paragraph(
            '8.3 本协议未尽事宜，依照中华人民共和国相关法律法规执行。',
          ),
        ]),
      ],
    );
  }
}