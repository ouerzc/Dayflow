# Feature Specification: Data Backup

**Feature Branch**: `main`

**Created**: 2026-07-08

**Status**: Draft

**Input**: User description: "开发一个数据备份功能，方便在不同机器间进行数据的导入导出功能，不需要支持视频的备份，备份日期和文本内容就行。"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Export Text Backup (Priority: P1)

用户希望从当前机器导出 Dayflow 的可携带备份，用于保存或迁移到另一台机器。备份应只包含日期、时间范围和文本性内容，例如 timeline 文本摘要、日记内容、每日站会文本和相关文字分类信息；不包含视频、截图、录屏或其他媒体文件。

**Why this priority**: 没有可靠导出就无法完成跨机器迁移，这是整个备份功能的最小可用能力。

**Independent Test**: 在存在多天文本记录且部分记录关联视频的机器上执行导出；导出结果可被保存为一个备份包，并能确认其中包含对应日期和文本内容且没有视频媒体文件。

**Acceptance Scenarios**:

1. **Given** 用户有 7 天 Dayflow 文本记录，**When** 用户导出全部备份，**Then** 生成的备份包含这 7 天的日期/时间和文本内容。
2. **Given** 某些记录有关联视频或截图，**When** 用户导出备份，**Then** 备份仍成功生成，且不包含视频、截图、录屏或媒体文件本体。
3. **Given** 用户没有任何可备份文本记录，**When** 用户尝试导出，**Then** 系统说明没有可导出的文本数据，且不会生成误导性的空备份。

---

### User Story 2 - Import Backup On Another Machine (Priority: P2)

用户希望在另一台机器上选择之前导出的备份包，并恢复其中的日期和文本内容，使这些记录能在 Dayflow 中继续浏览、搜索和用于日常回顾。

**Why this priority**: 导入是跨机器迁移的另一半；用户必须能把备份数据恢复到新设备才能获得完整价值。

**Independent Test**: 在一台没有原始数据的机器上导入备份包；导入后按备份中的日期查看记录，确认文本内容与导出前一致，且没有缺失或错误的视频占位。

**Acceptance Scenarios**:

1. **Given** 用户拥有一个有效备份包，**When** 用户在另一台机器导入该备份，**Then** 备份中的日期和文本记录出现在对应日期下。
2. **Given** 备份包中的记录包含日期、开始时间、结束时间和文本摘要，**When** 导入完成，**Then** 这些信息在 Dayflow 中保持原有含义和可读性。
3. **Given** 备份不包含视频媒体，**When** 导入完成，**Then** 恢复后的记录不会要求用户提供原视频，也不会显示为导入失败。

---

### User Story 3 - Review Import Safety (Priority: P3)

用户希望导入前知道备份是否有效、会新增多少文本记录，以及是否可能与当前机器已有记录重复，从而避免误覆盖本机数据。

**Why this priority**: 备份迁移经常发生在已有数据的机器上；清晰的导入确认能降低数据丢失和重复记录风险。

**Independent Test**: 在已有部分相同日期记录的机器上导入一个备份；导入前展示摘要和冲突处理方式，导入后既有记录不被静默覆盖。

**Acceptance Scenarios**:

1. **Given** 用户选择了一个备份包，**When** 系统读取备份内容，**Then** 用户能看到将导入的日期范围、文本记录数量和媒体排除说明。
2. **Given** 备份中包含与当前机器相同日期和时间范围的记录，**When** 用户确认导入，**Then** 系统按明确规则避免静默覆盖，并告知哪些记录被新增、跳过或保留。
3. **Given** 备份包无法识别或内容不完整，**When** 用户尝试导入，**Then** 系统拒绝导入并说明问题，不改变当前机器已有数据。

### Edge Cases

- 导出的日期范围内没有文本记录时，应明确告知用户没有可备份内容。
- 文本记录关联的视频、截图或录屏文件不存在时，导出仍应成功，因为媒体文件不在本功能范围内。
- 备份中存在空文本字段时，应保留对应日期和可识别记录结构，但不得把空内容显示为成功恢复的有意义文本。
- 备份包损坏、被截断或不是 Dayflow 备份时，应拒绝导入并保持现有数据不变。
- 备份包来自未来版本或包含当前版本不认识的文本字段时，应导入可理解的日期和文本内容，并向用户说明未导入的部分。
- 导入目标机器已有相同日期或相同时间范围的文本记录时，应避免静默覆盖，并提供可理解的导入结果摘要。
- 日期跨越本地日界线或 Dayflow 的日界线定义时，应保留记录所属日期，避免导入后跑到相邻日期。

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: 用户必须能够创建一个可携带的备份，备份包含 Dayflow 文本记录及其对应日期和时间范围。验收标准：从一组已知记录创建备份后，导入预览显示相同的记录数量和日期范围。
- **FR-002**: 备份必须排除视频、截图、录屏、缩略图和其他媒体文件本体。验收标准：导出包含媒体引用的记录时仍能成功，且导出结果明确标识为仅文本备份。
- **FR-003**: 用户必须能够选择导出全部可用文本记录或指定日期范围内的文本记录。验收标准：选择日期范围导出时，备份只包含属于该 Dayflow 日期范围的记录。
- **FR-004**: 导出完成后必须展示结果摘要，包括导出的日期范围、包含的文本记录数量，以及媒体已排除的确认信息。验收标准：用户无需在其他地方打开备份，也能确认本次备份包含什么。
- **FR-005**: 用户必须能够在另一台机器导入之前创建的备份。验收标准：将有效备份导入到一个空的 Dayflow 环境后，所有已备份日期和文本记录都能在原日期下看到。
- **FR-006**: 导入前必须预览备份内容，包括日期范围、文本记录数量，以及该备份是否为仅文本备份。验收标准：用户可以在预览后取消，且现有数据不发生改变。
- **FR-007**: 导入必须保留备份中的原始日期、时间范围、标题、摘要、笔记、分类和其他可读文本字段。验收标准：抽取一条样例记录，对比导出前和导入后，其日期/时间和文本值一致。
- **FR-008**: 导入时如果发现备份记录与现有记录重叠，必须避免静默覆盖。验收标准：出现重复或重叠时，导入结果说明哪些记录已新增、已跳过或已保留。
- **FR-009**: 无效、损坏或内容不完整的备份必须被拒绝，且不得改变现有 Dayflow 数据。验收标准：失败导入后，导入前已有记录保持不变，并向用户展示清晰错误说明。
- **FR-010**: 导入完成后必须提供清晰摘要，展示导入日期、已新增记录、已跳过记录和未导入内容。验收标准：用户无需查看内部文件即可理解导入结果。
- **FR-011**: 备份和导入必须不依赖网络连接或账户。验收标准：用户在离线状态下也可以完成导出和导入。
- **FR-012**: 备份必须包含足够的产品级版本和范围信息，使 Dayflow 能识别它是一个仅文本 Dayflow 备份。验收标准：本功能创建的备份在导入预览中会被识别为 Dayflow 文本备份。

### Key Entities *(include if feature involves data)*

- **Text Backup Package**: A user-created portable backup representing Dayflow text data for migration. Key attributes: creation date, backed-up date range, text record count, backup scope, product version information, and media-exclusion status.
- **Backed-Up Text Record**: A recoverable Dayflow record containing a Dayflow date, optional start/end time, title, summary, detailed notes, category labels, journal text, standup text, or other user-visible text content.
- **Import Preview**: A pre-import summary that lets the user verify backup validity, date range, record count, text-only scope, and potential overlaps before applying changes.
- **Import Result**: A post-import summary describing added, skipped, preserved, or rejected records and any content that could not be restored.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Users can create a text-only backup for 30 days of Dayflow records in under 2 minutes.
- **SC-002**: Users can import a valid 30-day text backup on another machine in under 5 minutes.
- **SC-003**: 100% of imported text records preserve their original Dayflow date and readable text content in validation tests.
- **SC-004**: 0 video, screenshot, screen recording, or other media files are included in backups created by this feature.
- **SC-005**: At least 95% of first-time users can complete export and import using product-visible prompts without external documentation.
- **SC-006**: Failed imports leave 100% of existing local text records unchanged in validation tests.

## Assumptions

- Backups are intended for personal cross-machine migration by the same user, not for multi-user collaboration or cloud sync.
- The first version backs up Dayflow's user-visible text records and their dates/times; raw recordings, screenshots, video summaries as media, and other media assets are out of scope.
- Existing local-first privacy expectations remain in place: users can export and import without sending backup data to a remote service.
- When duplicate or overlapping records are found during import, the safest default is to preserve existing local data and skip or separately report conflicting imported records rather than overwrite silently.
- A valid backup is created by Dayflow through this feature; arbitrary external files are not expected to import successfully.
