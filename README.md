# textbook-tutor · 中小学教材辅导（含全本纯文本语料）

覆盖小学 1–6 年级、初中 7–9 年级九科教材的静态知识库插件：按科目、年级、册别
解答知识点、概念定义、公式法则、作图与实验规范、答题方法和复习提纲。

## 包内结构

```text
plugin.json                         # 根清单：身份、展示名/简介、图标、合规声明
com.doubao/assets/icon.png          # 插件主图标
skills/textbook-tutor/
├── SKILL.md                        # 业务技能：触发描述、检索路由、作答规范、执行边界
├── assets/textbook-manifest.json   # 76 本教材清单（科目/版本/年级册别/语料路径）
├── references/                     # 九科细化手册 + 总览索引 + 拍题作答规范（11 份）
└── assets/corpus/<科目>/<册别>.txt  # 76 本教材纯文本语料（保留【第 N 页】页码标记）
```

## 覆盖科目与版本（对齐南通本地使用口径）

| 科目 | 版本 | 册数 | 手册 |
| --- | --- | --- | --- |
| 数学 | 人教版 | 18（1–9 年级上下） | references/math.md |
| 语文 | 统编版（人教） | 18（1–9 年级上下） | references/chinese.md |
| 英语 | 译林版（三年级起点） | 14（3–9 年级上下） | references/english.md |
| 物理 | 苏科版 | 4（8–9 年级上下） | references/physics.md |
| 化学 | 人教版 | 2（9 年级上下） | references/chemistry.md |
| 道德与法治 | 统编版（人教） | 6（7–9 年级上下） | references/politics.md |
| 历史 | 统编版（人教） | 6（7–9 年级上下） | references/history.md |
| 地理 | 人教版 | 4（7–8 年级上下） | references/geography.md |
| 生物 | 苏科版 | 4（7–8 年级上下） | references/biology.md |

## 检索链路

1. 先读 `references/` 对应手册，取定义、公式、规范、易错点（权威依据）；
2. 需要原书课文、例题、对话、单词表、页码时，按 manifest 的 `corpus_path` 读
   `assets/corpus/` 纯文本，关键词检索并定位到页；
3. 语料为 OCR/文本提取，可能有错字漏行；权威表述以手册为准，必要时再核对原 PDF。

## 数据说明

- 随包内容为九科细化手册、教材清单与 76 本纯文本语料；原始 76 本 PDF 未随包打包。
- `image` 版教材语料来自 OCR，可能存在错字、漏行；概念、定义、公式、规范以手册为准。
- 本插件为纯静态知识库，不连接远程 MCP 服务，无 `mcp.json`。

## 本地调试

```sh
dbx dev --plugin      # 本地加载业务技能并调试
dbx preview --plugin # 上传商店/企业测试版安装自测
```

## 提审前合规

- `isMinorIncluded`：**已填 `"true"`**（本插件面向未成年人）。
- `privacyPolicyUrl`：**已回填** `https://xiaomo-to-make-ai-beter.github.io/textbook-tutor-policy/`
  （GitHub Pages 静态页面；联系邮箱 qxm2025china@outlook.com，日期 2026-12-19）。政策内容变更后需重新发布该 Pages 仓库。
