# 习题生成任务

{subject_rule_block}

## 本轮任务（只出一档）
- 题型：{item_type_label}（内部代码 item_type={item_type}）
- 难度档：{difficulty_label}（difficulty={difficulty}）
- 目标生成 {count} 道（全部为本难度档）；若 grounding 不足可少于 {count}，禁止编造凑数
- 已生成题干（禁止同构照搬；换数字的经典计算题允许，但不要连续完全同骨架）：
{already_generated_stems_block}

## 通用硬性规则
1. 每个题型独立划分难度与题量（整章口径）：基础 3、进阶 4、挑战 3。本轮只负责当前难度档。
2. **优先经典题型，不要强求原创情境。** 先想「这类知识点在题库里通常怎么考」，再出题。
3. 难度定义：
   - 基础：识记、识别概念、单步套用/直接计算，条件直白
   - 进阶：变形、整理条件、积/商的小数位、去末尾 0 等；最多融合 2 个知识点
   - 挑战：多步、干扰条件、逆向、近似、综合；严禁仅一步无脑套公式
4. 所有考查点必须来自下方教材/知识点；解析写明对应知识点。
5. 应用题整章宜少；同一购物/超市故事最多 1 次。计算题优先「计算：a×b」「列竖式」「积有几位小数」等标准问法。
6. 填空题题干必须含 ______；简答/计算禁止用填空形式；禁止 LaTeX，用 Unicode（× ÷ ≈）。
7. 宁缺勿滥：可少于 {count}；禁止占位符伪造；不足时 insufficient_grounding=true。
{classic_templates_block}
{type_extra_block}
{repair_note_block}

## 课程元信息
{meta_json}

## 【RAG检索教材章节片段】
{chapter_text}

## 输出 JSON（唯一允许的输出）
{{
  "insufficient_grounding": false,
  "grounding_note": "",
  "exercises": [
    {{
      "item_type": "{item_type}",
      "stem": "具体题干",
      "options": [{{"label": "A", "text": "...", "is_correct": true}}, {{"label": "B", "text": "...", "is_correct": false}}, {{"label": "C", "text": "...", "is_correct": false}}, {{"label": "D", "text": "...", "is_correct": false}}],
      "answer_key": "参考答案",
      "rubric": "开放题评分要点（客观题可短）",
      "explanation": "解析，写明对应哪个知识点",
      "hints": ["一句短提示"],
      "difficulty": {difficulty},
      "knowledge_point": "本题主要考查的知识点名称"
    }}
  ]
}}

说明：选择题必须给 options；判断题 options 为「正确/错误」；非选择题 options 可省略。
优先保证每道题真实可作答；用经典题型凑齐配额，不要用假题或空洞故事填满。
