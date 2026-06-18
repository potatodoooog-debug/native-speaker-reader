# Friend Beta Handoff Message

Use this as the short message for the first technical macOS tester.

## English Version

```text
I have a private beta of MurMur Reader ready for a very small macOS test.

Scope:
- macOS 14+ on Apple Silicon.
- Private beta only, not a public release.
- The app is ad-hoc signed and not notarized yet, so macOS may require right-click > Open on first launch.
- No automatic updates yet.

What I want you to test:
1. Can you unzip and open the app?
2. Does the first-run flow make sense?
3. Can you load the Demo Article, select text, explain it, favorite it, reopen it from Favorites, and return with Back to Current?
4. If you are comfortable using your own provider API key, open Settings, choose a provider preset, paste your key, run Check Connection, then try explaining your own short text or PDF.
5. Please note where the UI feels confusing, crowded, too technical, or not trustworthy.

Privacy:
- Please do not send me your API key.
- The key should be entered only inside the app Settings and is stored in your macOS Keychain.
- If you share screenshots, please hide API keys, account pages, private document text, or anything sensitive.

Known limits:
- Current build is Apple Silicon only.
- Not notarized yet.
- iOS/iPadOS and Windows are not test targets yet.
- PDF saved explanations return to the saved page, but exact page-internal highlighting is not implemented yet.
```

## Chinese Version

```text
我这边有一个 MurMur Reader 的 macOS private beta，想找你做一轮很小范围的真实测试。

如果你更喜欢工程师路径，可以直接走 GitHub + 命令行：

```sh
git clone https://github.com/potatodoooog-debug/native-speaker-reader.git
cd native-speaker-reader
Scripts/verify-round.sh --no-ai-validation
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
open "dist/MurMur Reader.app"
```

范围：
- 目前只面向 macOS 14+ 的 Apple Silicon Mac。
- 这是 private beta，不是公开发布版。
- App 现在是 ad-hoc 签名，还没有 notarization，所以第一次打开时 macOS 可能需要右键 > Open。
- 目前没有自动更新。

想请你重点测试：
1. 能不能解压并打开 App？
2. 第一次打开后的流程是否直觉？
3. 能不能加载 Demo Article，选中文本，解释，收藏，从 Favorites 重新打开，再用 Back to Current 返回？
4. 如果你愿意用自己的 provider API key，可以打开 Settings，选择 provider preset，粘贴 key，运行 Check Connection，然后试着解释一段你自己的短文本或 PDF。
5. 请帮我留意哪些 UI 让你觉得困惑、拥挤、太技术化，或者不够可信。

隐私：
- 不要把你的 API key 发给我。
- API key 只需要在 App 的 Settings 里输入，会存到你自己的 macOS Keychain。
- 如果你要发截图，请遮住 API key、账号页面、私人文档内容或其他敏感信息。

已知限制：
- 当前 build 只支持 Apple Silicon。
- 还没有 notarized。
- iOS/iPadOS 和 Windows 暂时不是这轮测试目标。
- PDF 保存解释后可以回到保存时所在页，但还没有实现页内精确高亮。
```

Suggested attachment:

- `MurMur Reader-0.40.0-friend-beta.1-macos-arm64.zip`
- Optional: `Docs/friend-beta-test-guide.md`
- Optional for technical testers: `Docs/technical-tester-quickstart.md`
