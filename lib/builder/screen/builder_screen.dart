import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:mobile_wedding/builder/adapter/project_exporter.dart';
import 'package:mobile_wedding/builder/model/default_invitation_project.dart';
import 'package:mobile_wedding/builder/platform/upload_preview_url.dart'
    if (dart.library.html) 'package:mobile_wedding/builder/platform/upload_preview_url_web.dart';
import 'package:mobile_wedding/builder/model/invitation_media.dart';
import 'package:mobile_wedding/builder/model/invitation_project.dart';
import 'package:mobile_wedding/builder/model/uploaded_asset.dart';
import 'package:mobile_wedding/builder/model/invitation_section.dart';
import 'package:mobile_wedding/builder/widget/builder_mobile_preview.dart';
import 'package:mobile_wedding/builder/widget/export_button.dart';
import 'package:mobile_wedding/builder/widget/share_preview_panel.dart';

enum BuilderTab { invitation, share }

class BuilderScreen extends StatefulWidget {
  const BuilderScreen({super.key});

  @override
  State<BuilderScreen> createState() => _BuilderScreenState();
}

class _BuilderScreenState extends State<BuilderScreen> {
  BuilderTab _tab = BuilderTab.invitation;
  late InvitationProject _project = buildDefaultInvitationProject();
  final Map<String, UploadedAsset> _uploadedAssets = {};
  bool _isPlaying = false;
  int _uploadGeneration = 0;

  @override
  void dispose() {
    for (final asset in _uploadedAssets.values) {
      revokeUploadPreviewUrl(asset.previewPath);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('청첩장 빌더'),
        centerTitle: false,
        actions: [
          FilledButton.icon(
            onPressed: _importZip,
            icon: const Icon(Icons.file_open_outlined),
            label: const Text('가져오기'),
          ),
          const SizedBox(width: 8),
          ExportButton(
            project: _project,
            uploadedAssets: _uploadedAssets.values,
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: _resetProject,
            icon: const Icon(Icons.restart_alt),
            label: const Text('초기화'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade400,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: SegmentedButton<BuilderTab>(
              segments: const [
                ButtonSegment(value: BuilderTab.invitation, label: Text('청첩장')),
                ButtonSegment(value: BuilderTab.share, label: Text('링크 공유')),
              ],
              selected: {_tab},
              onSelectionChanged:
                  (selection) => setState(() => _tab = selection.single),
            ),
          ),
          Expanded(
            child:
                _tab == BuilderTab.invitation ? _invitationTab() : _shareTab(),
          ),
        ],
      ),
    );
  }

  Widget _invitationTab() {
    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: BuilderMobilePreview(
                project: _project,
                isPlaying: _isPlaying,
              ),
            ),
          ),
        ),
        SizedBox(width: 460, child: _sectionPanel()),
      ],
    );
  }

  Widget _shareTab() {
    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SharePreviewPanel(share: _project.share),
          ),
        ),
        SizedBox(width: 460, child: _shareEditor()),
      ],
    );
  }

  Widget _sectionPanel() {
    return Card(
      margin: const EdgeInsets.fromLTRB(0, 24, 24, 24),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '청첩장',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
                tooltip: _isPlaying ? '일시정지' : '미리보기 재생',
                onPressed: () => setState(() => _isPlaying = !_isPlaying),
              ),
            ],
          ),
          const Divider(height: 32),
          _announcementEditor(),
          const SizedBox(height: 12),
          _profileEditor(),
          const SizedBox(height: 12),
          _contentSectionEditor(),
          const SizedBox(height: 12),
          _endingEditor(),
          const SizedBox(height: 12),
          _footerEditor(),
        ],
      ),
    );
  }

  InvitationSection get _contentSection {
    final base =
        _project.sections.firstOrNull ??
        const InvitationSection(
          id: 'content',
          kind: InvitationSectionKind.greetingGallery,
          label: 'Content',
        );
    return _copySection(base, conversationItems: _project.contentItems);
  }

  Widget _announcementEditor() {
    return _sectionCard(
      title: '안내 섹션',
      icon: Icons.info_outline,
      color: const Color(0xFFEAF4FF),
      children: [
        TextFormField(
          key: const ValueKey('announcement_title'),
          initialValue: _project.announcement.displayTitle,
          decoration: const InputDecoration(labelText: '안내 제목'),
          onChanged: (value) => _updateAnnouncement(title: value),
        ),
        TextFormField(
          key: const ValueKey('announcement_date_venue'),
          initialValue: _project.announcement.dateVenue,
          decoration: const InputDecoration(labelText: '날짜/장소 안내'),
          onChanged: (value) => _updateAnnouncement(dateVenue: value),
        ),
        TextFormField(
          key: ValueKey('announcement_intro_image_$_uploadGeneration'),
          initialValue: _project.announcement.introImage,
          decoration: InputDecoration(
            labelText: '대표 이미지 경로',
            suffixIcon: IconButton(
              icon: const Icon(Icons.upload_file),
              tooltip: '이미지 업로드',
              onPressed: _pickAnnouncementImage,
            ),
          ),
          onChanged: (value) => _updateAnnouncement(introImage: value),
        ),
      ],
    );
  }

  Widget _profileEditor() {
    return _sectionCard(
      title: '프로필 섹션',
      icon: Icons.person_outline,
      color: const Color(0xFFF0E6FF),
      children: [
        TextFormField(
          key: const ValueKey('sender_display_name'),
          initialValue: _project.meta.senderDisplayName,
          decoration: const InputDecoration(labelText: '발신자 표시 이름'),
          onChanged: (value) => _updateMeta(senderDisplayName: value),
        ),
        TextFormField(
          key: ValueKey('profile_image_$_uploadGeneration'),
          initialValue: _project.profile.profileImage,
          decoration: InputDecoration(
            labelText: '프로필 이미지 경로',
            suffixIcon: IconButton(
              icon: const Icon(Icons.upload_file),
              tooltip: '이미지 업로드',
              onPressed: () => _pickProfileImage(isMain: true),
            ),
          ),
          onChanged: (value) => _updateProfile(profileImage: value),
        ),
        TextFormField(
          key: ValueKey('profile_tap_image_$_uploadGeneration'),
          initialValue: _project.profile.profileTapImage,
          decoration: InputDecoration(
            labelText: '프로필 탭 이미지 경로',
            suffixIcon: IconButton(
              icon: const Icon(Icons.upload_file),
              tooltip: '이미지 업로드',
              onPressed: () => _pickProfileImage(isMain: false),
            ),
          ),
          onChanged: (value) => _updateProfile(profileTapImage: value),
        ),
      ],
    );
  }

  Widget _contentSectionEditor() {
    final section = _contentSection;
    return _sectionCard(
      title: 'Content 섹션',
      icon: Icons.view_agenda_outlined,
      color: const Color(0xFFFFD180),
      trailing: FilledButton.icon(
        onPressed: () => _addConversationItem(section),
        icon: const Icon(Icons.add),
        label: const Text('Content 추가'),
      ),
      children: [
        if (_displayItems(section).isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('표시할 Content가 없습니다.'),
          )
        else
          _reorderableContentList(section),
      ],
    );
  }

  List<MapEntry<int, InvitationConversationItem>> _displayItems(
    InvitationSection section,
  ) {
    return section.conversationItems
        .asMap()
        .entries
        .where((e) => e.value.content.kind != InvitationContentKind.typing)
        .toList();
  }

  Widget _reorderableContentList(InvitationSection section) {
    final display = _displayItems(section);
    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      itemCount: display.length,
      onReorderItem: (oldIndex, newIndex) {
        final items = [...section.conversationItems];
        final realOld = display[oldIndex].key;
        final realNew = display[newIndex].key;
        final moved = items.removeAt(realOld);
        items.insert(realNew, moved);
        _replaceSelectedSection(
          _copySection(section, conversationItems: items),
        );
      },
      itemBuilder: (context, displayIndex) {
        final entry = display[displayIndex];
        return _conversationItemEditor(
          key: ValueKey(entry.value.id),
          section,
          entry.key,
          reorderIndex: displayIndex,
        );
      },
    );
  }

  Widget _endingEditor() {
    return _sectionCard(
      title: '엔딩 섹션',
      icon: Icons.favorite_border,
      color: const Color(0xFFFFEAF1),
      trailing: Switch(
        value: _project.ending.visible,
        onChanged: (value) => _updateEnding(visible: value),
      ),
      children: [
        TextFormField(
          key: const ValueKey('ending_message'),
          initialValue: _project.ending.message,
          minLines: 1,
          maxLines: 4,
          decoration: const InputDecoration(labelText: '엔딩 메시지'),
          onChanged: (value) => _updateEnding(message: value),
        ),
        TextFormField(
          key: const ValueKey('name_characters'),
          initialValue: _project.meta.nameCharacters.join(', '),
          decoration: const InputDecoration(
            labelText: '강조 글자 (쉼표 구분)',
            helperText: '예: 철, 수, ❤️, 영, 희',
          ),
          onChanged: (value) => _updateMeta(
            nameCharacters: value
                .split(',')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _footerEditor() {
    return _sectionCard(
      title: 'Footer 섹션',
      icon: Icons.notes_outlined,
      color: const Color(0xFFEAF7EC),
      trailing: Switch(
        value: _project.footer.visible,
        onChanged: (value) => _updateFooter(visible: value),
      ),
      children: [
        TextFormField(
          key: const ValueKey('footer_text'),
          initialValue: _project.footer.footerText,
          decoration: const InputDecoration(labelText: 'Footer 문구'),
          onChanged: (value) => _updateFooter(footerText: value),
        ),
        TextFormField(
          key: const ValueKey('app_version'),
          initialValue: _project.footer.appVersion,
          decoration: const InputDecoration(labelText: '앱 버전'),
          onChanged: (value) => _updateFooter(appVersion: value),
        ),
      ],
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Color color,
    required List<Widget> children,
    Widget? trailing,
  }) {
    return Card(
      color: color,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (trailing != null) trailing,
              ],
            ),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _conversationItemEditor(
    InvitationSection section,
    int index, {
    Key? key,
    int reorderIndex = 0,
  }) {
    final item = section.conversationItems[index];
    final isMeToYou = item.from == InvitationConversationUser.me;
    return Card(
      key: key,
      color: Colors.white,
      margin: const EdgeInsets.only(top: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: ReorderableDragStartListener(
              index: reorderIndex,
              child: const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Icon(
                    Icons.drag_handle,
                    size: 16,
                    color: Colors.black26,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _contentTypeLabel(item.content.kind),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    DropdownButton<bool>(
                      value: isMeToYou,
                      isDense: true,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(
                          value: true,
                          child: Text('우리 → 하객'),
                        ),
                        DropdownMenuItem(
                          value: false,
                          child: Text('하객 → 우리'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        _updateConversationItem(
                          section,
                          index,
                          from:
                              value
                                  ? InvitationConversationUser.me
                                  : InvitationConversationUser.you,
                          to:
                              value
                                  ? InvitationConversationUser.you
                                  : InvitationConversationUser.me,
                        );
                      },
                    ),
                    IconButton(
                      tooltip: '삭제',
                      onPressed: () => _removeConversationItem(section, index),
                      icon: const Icon(Icons.delete_outline, size: 18),
                    ),
                  ],
                ),
                Row(
                  children: [
                    const Text('Typing', style: TextStyle(fontSize: 13)),
                    const SizedBox(width: 4),
                    SizedBox(
                      height: 28,
                      child: FittedBox(
                        child: Switch(
                          value: item.typingEnabled,
                          onChanged:
                              (value) => _updateConversationItem(
                                section,
                                index,
                                typingEnabled: value,
                              ),
                        ),
                      ),
                    ),
                    if (item.typingEnabled) ...[
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 96,
                        child: TextFormField(
                          key: ValueKey('typing_ms_${item.id}'),
                          initialValue: item.typingDelayMs.toString(),
                          decoration: const InputDecoration(
                            suffixText: 'ms',
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                          onChanged: (value) {
                            final ms = int.tryParse(value);
                            if (ms != null) {
                              _updateConversationItem(
                                section,
                                index,
                                typingDelayMs: ms,
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                _contentEditor(section, index, item.content),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _contentEditor(
    InvitationSection section,
    int itemIndex,
    InvitationContentBlock content,
  ) {
    return switch (content.kind) {
      InvitationContentKind.text ||
      InvitationContentKind.richText => TextFormField(
        key: ValueKey('content_text_${section.id}_$itemIndex'),
        initialValue: content.text,
        minLines: 1,
        maxLines: 4,
        decoration: const InputDecoration(labelText: '문구'),
        onChanged:
            (value) => _updateConversationContent(
              section,
              itemIndex,
              _copyContent(content, text: value),
            ),
      ),
      InvitationContentKind.mediaList => _contentMediaListEditor(
        section,
        itemIndex,
        content,
      ),
      InvitationContentKind.map => _contentMapEditor(
        section,
        itemIndex,
        content,
      ),
      InvitationContentKind.copyableText => _copyableTextEditor(
        section,
        itemIndex,
        content,
      ),
      InvitationContentKind.copyableTextList => _copyableListEditor(
        section,
        itemIndex,
        content,
      ),
      InvitationContentKind.video => _videoContentEditor(
        section,
        itemIndex,
        content,
      ),
      InvitationContentKind.typing => const Padding(
        padding: EdgeInsets.only(top: 12),
        child: Text('typing'),
      ),
    };
  }

  Widget _contentMediaListEditor(
    InvitationSection section,
    int itemIndex,
    InvitationContentBlock content,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        if (content.media.isNotEmpty)
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: content.media.length,
            onReorderItem: (oldIndex, newIndex) {
              final reordered = [...content.media];
              final moved = reordered.removeAt(oldIndex);
              reordered.insert(newIndex, moved);
              _updateConversationContent(
                section,
                itemIndex,
                _copyContent(content, media: reordered),
              );
            },
            itemBuilder: (context, i) => _contentMediaEditor(
              key: ValueKey(content.media[i].id),
              section,
              itemIndex,
              content,
              i,
              reorderIndex: i,
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => _addContentMedia(section, itemIndex, content),
            icon: const Icon(Icons.add_photo_alternate, size: 18),
            label: const Text('이미지/영상 추가'),
          ),
        ),
      ],
    );
  }

  Widget _contentMapEditor(
    InvitationSection section,
    int itemIndex,
    InvitationContentBlock content,
  ) {
    return Column(
      children: [
        if (content.media.isEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _addContentMedia(section, itemIndex, content),
              icon: const Icon(Icons.add_photo_alternate),
              label: const Text('지도 이미지 추가'),
            ),
          )
        else
          _contentMediaEditor(section, itemIndex, content, 0),
        TextFormField(
          key: ValueKey('map_naver_${section.id}_$itemIndex'),
          initialValue: content.fields['naverMapLink'] ?? '',
          decoration: const InputDecoration(labelText: '네이버 지도 링크'),
          onChanged:
              (value) => _updateConversationContent(
                section,
                itemIndex,
                _copyContent(
                  content,
                  fields: {...content.fields, 'naverMapLink': value},
                ),
              ),
        ),
        TextFormField(
          key: ValueKey('map_kakao_${section.id}_$itemIndex'),
          initialValue: content.fields['kakaoMapLink'] ?? '',
          decoration: const InputDecoration(labelText: '카카오 지도 링크'),
          onChanged:
              (value) => _updateConversationContent(
                section,
                itemIndex,
                _copyContent(
                  content,
                  fields: {...content.fields, 'kakaoMapLink': value},
                ),
              ),
        ),
      ],
    );
  }

  Widget _copyableTextEditor(
    InvitationSection section,
    int itemIndex,
    InvitationContentBlock content,
  ) {
    return Column(
      children: [
        TextFormField(
          key: ValueKey('copy_desc_${section.id}_$itemIndex'),
          initialValue: content.description,
          decoration: const InputDecoration(labelText: '설명'),
          onChanged:
              (value) => _updateConversationContent(
                section,
                itemIndex,
                _copyContent(content, description: value),
              ),
        ),
        TextFormField(
          key: ValueKey('copy_texts_${section.id}_$itemIndex'),
          initialValue: content.copyableTexts.join('\n'),
          minLines: 1,
          maxLines: 4,
          decoration: const InputDecoration(labelText: '복사 텍스트'),
          onChanged:
              (value) => _updateConversationContent(
                section,
                itemIndex,
                _copyContent(content, copyableTexts: _splitLines(value)),
              ),
        ),
      ],
    );
  }

  Widget _copyableListEditor(
    InvitationSection section,
    int itemIndex,
    InvitationContentBlock content,
  ) {
    return Column(
      children: [
        TextFormField(
          key: ValueKey('copy_title_${section.id}_$itemIndex'),
          initialValue: content.title,
          decoration: const InputDecoration(labelText: '제목'),
          onChanged:
              (value) => _updateConversationContent(
                section,
                itemIndex,
                _copyContent(content, title: value),
              ),
        ),
        TextFormField(
          key: ValueKey('copy_list_${section.id}_$itemIndex'),
          initialValue:
              content.copyableGroups.isNotEmpty
                  ? _formatCopyableGroups(content.copyableGroups)
                  : content.copyableTexts.join('\n'),
          minLines: 1,
          maxLines: 8,
          decoration: const InputDecoration(
            labelText: '항목',
            helperText: '첫 줄은 라벨, 다음 줄부터 복사할 내용입니다. 여러 묶음은 --- 로 구분합니다.',
          ),
          onChanged:
              (value) => _updateConversationContent(
                section,
                itemIndex,
                _copyContent(
                  content,
                  copyableTexts:
                      content.copyableGroups.isEmpty ? _splitLines(value) : [],
                  copyableGroups:
                      content.copyableGroups.isEmpty
                          ? const []
                          : _parseCopyableGroups(value),
                ),
              ),
        ),
      ],
    );
  }

  Widget _videoContentEditor(
    InvitationSection section,
    int itemIndex,
    InvitationContentBlock content,
  ) {
    final media =
        content.media.firstOrNull ??
        InvitationMedia.video(
          id: '${section.id}_content_${itemIndex + 1}_video',
          path: '',
          thumbnailPath: '',
          isWidthBigger: true,
        );
    return Column(
      children: [
        TextFormField(
          key: ValueKey('video_path_${section.id}_$itemIndex'),
          initialValue: media.path,
          decoration: const InputDecoration(labelText: '영상 경로'),
          onChanged:
              (value) => _replaceContentMedia(
                section,
                itemIndex,
                content,
                0,
                InvitationMedia.video(
                  id: media.id,
                  path: value,
                  thumbnailPath: media.thumbnailPath ?? '',
                  isWidthBigger: media.isWidthBigger,
                  alignment: media.alignment,
                ),
              ),
        ),
        TextFormField(
          key: ValueKey('video_thumb_${section.id}_$itemIndex'),
          initialValue: media.thumbnailPath ?? '',
          decoration: const InputDecoration(labelText: '썸네일 경로'),
          onChanged:
              (value) => _replaceContentMedia(
                section,
                itemIndex,
                content,
                0,
                InvitationMedia.video(
                  id: media.id,
                  path: media.path,
                  thumbnailPath: value,
                  isWidthBigger: media.isWidthBigger,
                  alignment: media.alignment,
                ),
              ),
        ),
        _alignmentField(
          value: media.alignment,
          onChanged:
              (value) => _replaceContentMedia(
                section,
                itemIndex,
                content,
                0,
                InvitationMedia.video(
                  id: media.id,
                  path: media.path,
                  thumbnailPath: media.thumbnailPath ?? '',
                  isWidthBigger: media.isWidthBigger,
                  alignment: value,
                ),
              ),
        ),
      ],
    );
  }

  Widget _contentMediaEditor(
    InvitationSection section,
    int itemIndex,
    InvitationContentBlock content,
    int mediaIndex, {
    Key? key,
    int reorderIndex = 0,
  }) {
    final media = content.media[mediaIndex];
    final isVideo = media.kind == InvitationMediaKind.video;
    return Card(
      key: key,
      color: const Color(0xFFF9F9F9),
      margin: const EdgeInsets.only(left: 12, top: 6),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: Color(0xFFE0E0E0), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: ReorderableDragStartListener(
              index: reorderIndex,
              child: const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 2),
                  child: Icon(
                    Icons.drag_handle,
                    size: 14,
                    color: Colors.black26,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Row(
              children: [
                Text(
                  '미디어 ${mediaIndex + 1}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<bool>(
                  value: isVideo,
                  isDense: true,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: false, child: Text('이미지')),
                    DropdownMenuItem(value: true, child: Text('비디오')),
                  ],
                  onChanged:
                      (value) => _replaceContentMedia(
                        section,
                        itemIndex,
                        content,
                        mediaIndex,
                        _mediaWithKind(
                          media,
                          value == true
                              ? InvitationMediaKind.video
                              : InvitationMediaKind.localImage,
                        ),
                      ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.upload_file, size: 18),
                  tooltip: '업로드',
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed:
                      () => _pickContentMediaFile(
                        section,
                        itemIndex,
                        content,
                        mediaIndex,
                      ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18),
                  tooltip: '삭제',
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed:
                      () => _removeContentMedia(
                        section,
                        itemIndex,
                        content,
                        mediaIndex,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            TextFormField(
              key: ValueKey('content_media_${media.id}_${media.kind.name}'),
              initialValue: media.path,
              decoration: InputDecoration(
                labelText: isVideo ? '영상 경로' : '이미지 경로',
                isDense: true,
              ),
              onChanged:
                  (value) => _replaceContentMedia(
                    section,
                    itemIndex,
                    content,
                    mediaIndex,
                    _copyMedia(media, path: value),
                  ),
            ),
            if (isVideo)
              TextFormField(
                key: ValueKey('content_media_thumb_${media.id}'),
                initialValue: media.thumbnailPath ?? '',
                decoration: InputDecoration(
                  labelText: '썸네일 경로',
                  isDense: true,
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.upload_file, size: 18),
                    tooltip: '썸네일 업로드',
                    onPressed:
                        () => _pickContentMediaFile(
                          section,
                          itemIndex,
                          content,
                          mediaIndex,
                          isThumbnail: true,
                        ),
                  ),
                ),
                onChanged:
                    (value) => _replaceContentMedia(
                      section,
                      itemIndex,
                      content,
                      mediaIndex,
                      _copyMedia(media, thumbnailPath: value),
                    ),
              ),
            SizedBox(
              width: 140,
              child: _alignmentField(
                value: media.alignment,
                onChanged:
                    (value) => _replaceContentMedia(
                      section,
                      itemIndex,
                      content,
                      mediaIndex,
                      _copyMedia(media, alignment: value),
                    ),
              ),
            ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _alignmentField({
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    final normalized =
        const ['center', 'topCenter', 'bottomCenter'].contains(value)
            ? value
            : 'center';
    return DropdownButtonFormField<String>(
      value: normalized,
      decoration: const InputDecoration(labelText: '정렬'),
      items: const [
        DropdownMenuItem(value: 'center', child: Text('가운데')),
        DropdownMenuItem(value: 'topCenter', child: Text('위')),
        DropdownMenuItem(value: 'bottomCenter', child: Text('아래')),
      ],
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  }

  String _contentTypeLabel(InvitationContentKind kind) {
    return switch (kind) {
      InvitationContentKind.text => '텍스트',
      InvitationContentKind.richText => '강조 텍스트',
      InvitationContentKind.mediaList => '이미지/영상 목록',
      InvitationContentKind.map => '지도',
      InvitationContentKind.copyableText => '복사 텍스트',
      InvitationContentKind.copyableTextList => '복사 목록',
      InvitationContentKind.video => '비디오',
      InvitationContentKind.typing => '타이핑 표시',
    };
  }

  String _formatCopyableGroups(List<InvitationAccountGroup> groups) {
    return groups
        .map((group) => [group.label, ...group.accounts].join('\n'))
        .join('\n---\n');
  }

  List<InvitationAccountGroup> _parseCopyableGroups(String value) {
    final groups = <InvitationAccountGroup>[];
    final chunks = value.split(RegExp(r'\n\s*---\s*\n'));
    for (var i = 0; i < chunks.length; i++) {
      final lines = _splitLines(chunks[i]);
      if (lines.isEmpty) continue;
      groups.add(
        InvitationAccountGroup(
          id: 'copyable_group_${i + 1}',
          label: lines.first,
          accounts: lines.skip(1).toList(),
        ),
      );
    }
    return groups;
  }

  Widget _shareEditor() {
    return Card(
      margin: const EdgeInsets.fromLTRB(0, 24, 24, 24),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '링크 공유',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          TextFormField(
            initialValue: _project.share.ogTitle,
            decoration: const InputDecoration(labelText: '공유 제목'),
            onChanged: (value) => _updateShare(ogTitle: value),
          ),
          TextFormField(
            initialValue: _project.share.ogDescription,
            decoration: const InputDecoration(labelText: '공유 설명'),
            onChanged: (value) => _updateShare(ogDescription: value),
          ),
          TextFormField(
            initialValue: _project.share.ogImage,
            decoration: InputDecoration(
              labelText: '공유 이미지 URL/경로',
              suffixIcon: IconButton(
                icon: const Icon(Icons.upload_file),
                tooltip: '이미지 업로드',
                onPressed: _pickShareOgImage,
              ),
            ),
            onChanged: (value) => _updateShare(ogImage: value),
          ),
        ],
      ),
    );
  }

  Future<void> _importZip() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
      withData: true,
    );
    final bytes = result?.files.single.bytes;
    if (bytes == null) return;

    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      final projectFile = archive.files.firstWhere(
        (f) => f.name == 'wedding_builder_project.json',
      );
      final json = jsonDecode(utf8.decode(projectFile.content as List<int>))
          as Map<String, Object?>;
      var project = InvitationProject.fromJson(json);

      final assetFiles = <String, ArchiveFile>{};
      for (final file in archive.files) {
        if (file.name.startsWith('assets/') && file.isFile) {
          assetFiles[file.name] = file;
        }
      }

      String restoreAsset(String path, String assetId) {
        final file = assetFiles[path];
        if (file == null) return path;
        final fileBytes = Uint8List.fromList(file.content as List<int>);
        final mime = _mimeTypeForFileName(path);
        final previewUrl = createUploadPreviewUrl(fileBytes, mime);
        _discardUploadedAsset(assetId);
        _uploadedAssets[assetId] = UploadedAsset(
          mediaId: assetId,
          originalName: path.split('/').last,
          exportPath: path,
          previewPath: previewUrl,
          bytes: fileBytes,
        );
        return previewUrl;
      }

      final introPreview = restoreAsset(
        project.announcement.introImage,
        ProjectExporter.announcementIntroAssetId,
      );
      final ogPreview = restoreAsset(
        project.share.ogImage,
        ProjectExporter.shareOgAssetId,
      );

      project = InvitationProject(
        schemaVersion: project.schemaVersion,
        contentDriven: project.contentDriven,
        meta: project.meta,
        announcement: InvitationAnnouncement(
          groomName: project.announcement.groomName,
          brideName: project.announcement.brideName,
          title: project.announcement.title,
          introImage: introPreview,
          dateVenue: project.announcement.dateVenue,
        ),
        profile: InvitationProfile(
          profileImage: restoreAsset(
            project.profile.profileImage,
            'profile_image',
          ),
          profileTapImage: restoreAsset(
            project.profile.profileTapImage,
            'profile_tap_image',
          ),
        ),
        share: InvitationShare(
          ogTitle: project.share.ogTitle,
          ogDescription: project.share.ogDescription,
          ogImage: ogPreview,
        ),
        ending: project.ending,
        footer: project.footer,
        contentItems: project.contentItems.map((item) {
          final media = item.content.media.map((m) {
            final preview = restoreAsset(m.path, m.id);
            var restored = InvitationMedia(
              id: m.id,
              kind: m.kind,
              path: preview,
              thumbnailPath: m.thumbnailPath,
              isWidthBigger: m.isWidthBigger,
              alignment: m.alignment,
            );
            if (m.thumbnailPath != null && m.thumbnailPath!.isNotEmpty) {
              final thumbPreview = restoreAsset(
                m.thumbnailPath!,
                '${m.id}_thumb',
              );
              restored = InvitationMedia(
                id: m.id,
                kind: m.kind,
                path: restored.path,
                thumbnailPath: thumbPreview,
                isWidthBigger: m.isWidthBigger,
                alignment: m.alignment,
              );
            }
            return restored;
          }).toList();
          return InvitationConversationItem(
            id: item.id,
            from: item.from,
            to: item.to,
            delayMs: item.delayMs,
            typingEnabled: item.typingEnabled,
            typingDelayMs: item.typingDelayMs,
            content: InvitationContentBlock(
              kind: item.content.kind,
              text: item.content.text,
              title: item.content.title,
              description: item.content.description,
              copyableTexts: item.content.copyableTexts,
              copyableGroups: item.content.copyableGroups,
              media: media,
              fields: item.content.fields,
            ),
          );
        }).toList(),
        sections: project.sections,
      );

      _uploadGeneration++;
      setState(() {
        _project = project;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('프로젝트를 가져왔습니다.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('가져오기 실패: $e')),
        );
      }
    }
  }

  void _resetProject() {
    showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('초기화'),
        content: const Text('Content를 모두 삭제하고 엔딩/Footer를 숨기시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('초기화'),
          ),
        ],
      ),
    ).then((confirmed) {
      if (confirmed != true) return;
      setState(() {
        _project = _copyProject(
          contentItems: const [],
          ending: InvitationEnding(
            message: _project.ending.message,
            visible: false,
          ),
          footer: InvitationFooter(
            footerText: _project.footer.footerText,
            appVersion: _project.footer.appVersion,
            visible: false,
          ),
        );
      });
    });
  }

  void _replaceSelectedSection(InvitationSection section) {
    setState(() {
      _project = _copyProject(contentItems: section.conversationItems);
    });
  }

  Future<void> _pickAnnouncementImage() async {
    final previewPath = await _pickImageAsset(
      assetId: ProjectExporter.announcementIntroAssetId,
      exportPathForName:
          (name) => _generatedStandaloneAssetPath('announcement_intro', name),
    );
    if (previewPath == null) return;
    _uploadGeneration++;
    _updateAnnouncement(introImage: previewPath, keepUploadedAsset: true);
  }

  Future<void> _pickShareOgImage() async {
    final previewPath = await _pickImageAsset(
      assetId: ProjectExporter.shareOgAssetId,
      exportPathForName:
          (name) => _generatedStandaloneAssetPath('share_og', name),
    );
    if (previewPath == null) return;
    _uploadGeneration++;
    _updateShare(ogImage: previewPath, keepUploadedAsset: true);
  }

  Future<String?> _pickImageAsset({
    required String assetId,
    required String Function(String originalName) exportPathForName,
  }) async {
    final result = await FilePicker.pickFiles(
      type: FileType.image,
      withData: true,
    );
    final file = result?.files.single;
    final bytes = file?.bytes;
    if (file == null || bytes == null) return null;

    _discardUploadedAsset(assetId);

    final uploadBytes = Uint8List.fromList(bytes);
    final previewPath = createUploadPreviewUrl(
      uploadBytes,
      _mimeTypeForFileName(file.name),
    );
    _uploadedAssets[assetId] = UploadedAsset(
      mediaId: assetId,
      originalName: file.name,
      exportPath: exportPathForName(file.name),
      previewPath: previewPath,
      bytes: uploadBytes,
    );
    return previewPath;
  }

  String _mimeTypeForFileName(String name) {
    return switch (_safeExtension(name)) {
      '.png' => 'image/png',
      '.gif' => 'image/gif',
      '.webp' => 'image/webp',
      '.svg' => 'image/svg+xml',
      _ => 'image/jpeg',
    };
  }

  String _generatedContentAssetPath(
    InvitationSection section,
    InvitationConversationItem item,
    int index,
    String originalName,
  ) {
    final extension = _safeExtension(originalName);
    return 'assets/images/generated/${section.id}_${item.id}_${index + 1}$extension';
  }

  String _generatedStandaloneAssetPath(String name, String originalName) {
    final extension = _safeExtension(originalName);
    return 'assets/images/generated/$name$extension';
  }

  String _safeExtension(String name) {
    final dot = name.lastIndexOf('.');
    if (dot == -1) return '.jpg';
    final extension = name.substring(dot).toLowerCase();
    if (!RegExp(r'^[.][a-z0-9]+$').hasMatch(extension)) return '.jpg';
    return extension;
  }

  Future<void> _addConversationItem(InvitationSection section) async {
    final kind = await showDialog<InvitationContentKind>(
      context: context,
      builder:
          (context) => SimpleDialog(
            title: const Text('Content 타입 선택'),
            children:
                InvitationContentKind.values
                    .where((kind) => kind != InvitationContentKind.typing)
                    .map(
                      (kind) => SimpleDialogOption(
                        onPressed: () => Navigator.pop(context, kind),
                        child: Text(_contentTypeLabel(kind)),
                      ),
                    )
                    .toList(),
          ),
    );
    if (kind == null) return;

    final id = '${section.id}_content_${section.conversationItems.length + 1}';
    _replaceSelectedSection(
      _copySection(
        section,
        conversationItems: [
          ...section.conversationItems,
          InvitationConversationItem(
            id: id,
            content: _defaultContentForItem(kind, id),
          ),
        ],
      ),
    );
  }

  void _removeConversationItem(InvitationSection section, int index) {
    final item = section.conversationItems[index];
    for (final media in item.content.media) {
      _discardUploadedAsset(media.id);
    }
    final items = [...section.conversationItems]..removeAt(index);
    _replaceSelectedSection(
      _copySection(section, conversationItems: items),
    );
  }

  void _updateConversationItem(
    InvitationSection section,
    int index, {
    InvitationConversationUser? from,
    InvitationConversationUser? to,
    int? delayMs,
    bool? typingEnabled,
    int? typingDelayMs,
  }) {
    final items = [...section.conversationItems];
    final item = items[index];
    items[index] = InvitationConversationItem(
      id: item.id,
      from: from ?? item.from,
      to: to ?? item.to,
      delayMs: delayMs ?? item.delayMs,
      typingEnabled: typingEnabled ?? item.typingEnabled,
      typingDelayMs: typingDelayMs ?? item.typingDelayMs,
      content: item.content,
    );
    _replaceSelectedSection(_copySection(section, conversationItems: items));
  }

  void _updateConversationContent(
    InvitationSection section,
    int index,
    InvitationContentBlock content,
  ) {
    final items = [...section.conversationItems];
    final item = items[index];
    items[index] = InvitationConversationItem(
      id: item.id,
      from: item.from,
      to: item.to,
      delayMs: item.delayMs,
      typingEnabled: item.typingEnabled,
      typingDelayMs: item.typingDelayMs,
      content: content,
    );
    _replaceSelectedSection(_copySection(section, conversationItems: items));
  }

  void _addContentMedia(
    InvitationSection section,
    int itemIndex,
    InvitationContentBlock content,
  ) {
    final item = section.conversationItems[itemIndex];
    final nextIndex = content.media.length + 1;
    final kind =
        content.kind == InvitationContentKind.video
            ? InvitationMediaKind.video
            : InvitationMediaKind.localImage;
    final media = InvitationMedia(
      id: '${item.id}_media_$nextIndex',
      kind: kind,
      path:
          kind == InvitationMediaKind.video
              ? ''
              : 'assets/images/generated/new_image.jpg',
      thumbnailPath: kind == InvitationMediaKind.video ? '' : null,
      isWidthBigger: true,
    );
    _updateConversationContent(
      section,
      itemIndex,
      _copyContent(content, media: [...content.media, media]),
    );
  }

  void _replaceContentMedia(
    InvitationSection section,
    int itemIndex,
    InvitationContentBlock content,
    int mediaIndex,
    InvitationMedia media, {
    bool keepUploadedAsset = false,
  }) {
    final mediaList = [...content.media];
    if (mediaIndex >= mediaList.length) {
      mediaList.add(media);
    } else {
      final current = mediaList[mediaIndex];
      if (!keepUploadedAsset &&
          (current.id != media.id || current.path != media.path)) {
        _discardUploadedAsset(current.id);
      }
      mediaList[mediaIndex] = media;
    }
    _updateConversationContent(
      section,
      itemIndex,
      _copyContent(content, media: mediaList),
    );
  }

  void _removeContentMedia(
    InvitationSection section,
    int itemIndex,
    InvitationContentBlock content,
    int mediaIndex,
  ) {
    _discardUploadedAsset(content.media[mediaIndex].id);
    final media = [...content.media]..removeAt(mediaIndex);
    _updateConversationContent(
      section,
      itemIndex,
      _copyContent(content, media: media),
    );
  }

  Future<void> _pickContentMediaFile(
    InvitationSection section,
    int itemIndex,
    InvitationContentBlock content,
    int mediaIndex, {
    bool isThumbnail = false,
  }) async {
    final item = section.conversationItems[itemIndex];
    final media = content.media[mediaIndex];
    final assetId = isThumbnail ? '${media.id}_thumb' : media.id;
    final previewPath = await _pickImageAsset(
      assetId: assetId,
      exportPathForName:
          (name) => _generatedContentAssetPath(section, item, mediaIndex, name),
    );
    if (previewPath == null) return;
    if (isThumbnail) {
      _replaceContentMedia(
        section,
        itemIndex,
        content,
        mediaIndex,
        _copyMedia(media, thumbnailPath: previewPath),
        keepUploadedAsset: true,
      );
    } else {
      _replaceContentMedia(
        section,
        itemIndex,
        content,
        mediaIndex,
        _copyMedia(
          media,
          kind:
              media.kind == InvitationMediaKind.video
                  ? InvitationMediaKind.video
                  : InvitationMediaKind.localImage,
          path: previewPath,
        ),
        keepUploadedAsset: true,
      );
    }
  }

  void _discardUploadedAsset(String mediaId) {
    final removed = _uploadedAssets.remove(mediaId);
    if (removed != null) {
      revokeUploadPreviewUrl(removed.previewPath);
    }
  }

  void _updateAnnouncement({
    String? title,
    String? introImage,
    String? dateVenue,
    bool keepUploadedAsset = false,
  }) {
    if (introImage != null && !keepUploadedAsset) {
      _discardUploadedAsset(ProjectExporter.announcementIntroAssetId);
    }
    setState(() {
      _project = _copyProject(
        announcement: InvitationAnnouncement(
          groomName: _project.announcement.groomName,
          brideName: _project.announcement.brideName,
          title: title ?? _project.announcement.title,
          introImage: introImage ?? _project.announcement.introImage,
          dateVenue: dateVenue ?? _project.announcement.dateVenue,
        ),
      );
    });

  }

  void _updateMeta({
    String? appTitle,
    String? senderDisplayName,
    List<String>? nameCharacters,
  }) {
    setState(() {
      _project = _copyProject(
        meta: InvitationMeta(
          appTitle: appTitle ?? _project.meta.appTitle,
          nameCharacters: nameCharacters ?? _project.meta.nameCharacters,
          senderDisplayName:
              senderDisplayName ?? _project.meta.senderDisplayName,
          typingGif: _project.meta.typingGif,
        ),
      );
    });
  }

  void _updateProfile({String? profileImage, String? profileTapImage}) {
    setState(() {
      _project = _copyProject(
        profile: InvitationProfile(
          profileImage: profileImage ?? _project.profile.profileImage,
          profileTapImage:
              profileTapImage ?? _project.profile.profileTapImage,
        ),
      );
    });
  }

  Future<void> _pickProfileImage({required bool isMain}) async {
    final assetId = isMain ? 'profile_image' : 'profile_tap_image';
    final previewPath = await _pickImageAsset(
      assetId: assetId,
      exportPathForName:
          (name) => _generatedStandaloneAssetPath(assetId, name),
    );
    if (previewPath == null) return;
    _uploadGeneration++;
    if (isMain) {
      _updateProfile(profileImage: previewPath);
    } else {
      _updateProfile(profileTapImage: previewPath);
    }
  }

  void _updateEnding({String? message, bool? visible}) {
    setState(() {
      _project = _copyProject(
        ending: InvitationEnding(
          message: message ?? _project.ending.message,
          visible: visible ?? _project.ending.visible,
        ),
      );
    });
  }

  void _updateFooter({String? footerText, String? appVersion, bool? visible}) {
    setState(() {
      _project = _copyProject(
        footer: InvitationFooter(
          footerText: footerText ?? _project.footer.footerText,
          appVersion: appVersion ?? _project.footer.appVersion,
          visible: visible ?? _project.footer.visible,
        ),
      );
    });
  }

  void _updateShare({
    String? ogTitle,
    String? ogDescription,
    String? ogImage,
    bool keepUploadedAsset = false,
  }) {
    if (ogImage != null && !keepUploadedAsset) {
      _discardUploadedAsset(ProjectExporter.shareOgAssetId);
    }
    setState(() {
      _project = _copyProject(
        share: InvitationShare(
          ogTitle: ogTitle ?? _project.share.ogTitle,
          ogDescription: ogDescription ?? _project.share.ogDescription,
          ogImage: ogImage ?? _project.share.ogImage,
        ),
      );
    });

  }

  InvitationProject _copyProject({
    InvitationMeta? meta,
    InvitationAnnouncement? announcement,
    InvitationProfile? profile,
    InvitationShare? share,
    InvitationEnding? ending,
    InvitationFooter? footer,
    List<InvitationConversationItem>? contentItems,
    List<InvitationSection>? sections,
  }) {
    return InvitationProject(
      schemaVersion: _project.schemaVersion,
      contentDriven: _project.contentDriven,
      meta: meta ?? _project.meta,
      announcement: announcement ?? _project.announcement,
      profile: profile ?? _project.profile,
      share: share ?? _project.share,
      ending: ending ?? _project.ending,
      footer: footer ?? _project.footer,
      contentItems: contentItems ?? _project.contentItems,
      sections: sections ?? _project.sections,
    );
  }

  InvitationSection _copySection(
    InvitationSection section, {
    bool? enabled,
    List<InvitationMessage>? messages,
    List<InvitationMedia>? media,
    List<InvitationConversationItem>? conversationItems,
  }) {
    return InvitationSection(
      id: section.id,
      kind: section.kind,
      label: section.label,
      enabled: enabled ?? section.enabled,
      messages: messages ?? section.messages,
      media: media ?? section.media,
      conversationItems: conversationItems ?? section.conversationItems,
      fields: section.fields,
      accountGroups: section.accountGroups,
    );
  }

  InvitationContentBlock _defaultContentForItem(
    InvitationContentKind kind,
    String itemId,
  ) {
    return switch (kind) {
      InvitationContentKind.text => const InvitationContentBlock(
        kind: InvitationContentKind.text,
        text: '새 메시지',
      ),
      InvitationContentKind.richText => const InvitationContentBlock(
        kind: InvitationContentKind.richText,
        text: '새 **메시지**',
      ),
      InvitationContentKind.mediaList => InvitationContentBlock(
        kind: InvitationContentKind.mediaList,
        media: [
          InvitationMedia(
            id: '${itemId}_media_1',
            kind: InvitationMediaKind.localImage,
            path: 'assets/images/generated/new_image.jpg',
            isWidthBigger: true,
          ),
        ],
      ),
      InvitationContentKind.map => InvitationContentBlock(
        kind: InvitationContentKind.map,
        media: [
          InvitationMedia(
            id: '${itemId}_map_1',
            kind: InvitationMediaKind.localImage,
            path: 'assets/images/generated/map.jpg',
            isWidthBigger: true,
          ),
        ],
      ),
      InvitationContentKind.copyableText => const InvitationContentBlock(
        kind: InvitationContentKind.copyableText,
        description: '복사할 내용',
        copyableTexts: ['계좌번호'],
      ),
      InvitationContentKind.copyableTextList => const InvitationContentBlock(
        kind: InvitationContentKind.copyableTextList,
        title: '복사 목록',
        copyableTexts: ['항목 1'],
      ),
      InvitationContentKind.video => InvitationContentBlock(
        kind: InvitationContentKind.video,
        media: [
          InvitationMedia(
            id: '${itemId}_video_1',
            kind: InvitationMediaKind.video,
            path: '',
            thumbnailPath: '',
            isWidthBigger: true,
          ),
        ],
      ),
      InvitationContentKind.typing => const InvitationContentBlock(
        kind: InvitationContentKind.typing,
      ),
    };
  }

  InvitationContentBlock _copyContent(
    InvitationContentBlock content, {
    String? text,
    String? title,
    String? description,
    List<String>? copyableTexts,
    List<InvitationAccountGroup>? copyableGroups,
    List<InvitationMedia>? media,
    Map<String, String>? fields,
  }) {
    return InvitationContentBlock(
      kind: content.kind,
      text: text ?? content.text,
      title: title ?? content.title,
      description: description ?? content.description,
      copyableTexts: copyableTexts ?? content.copyableTexts,
      copyableGroups: copyableGroups ?? content.copyableGroups,
      media: media ?? content.media,
      fields: fields ?? content.fields,
    );
  }

  InvitationMedia _copyMedia(
    InvitationMedia media, {
    InvitationMediaKind? kind,
    String? path,
    String? thumbnailPath,
    String? alignment,
  }) {
    return InvitationMedia(
      id: media.id,
      kind: kind ?? media.kind,
      path: path ?? media.path,
      thumbnailPath: thumbnailPath ?? media.thumbnailPath,
      isWidthBigger: media.isWidthBigger,
      alignment: alignment ?? media.alignment,
    );
  }

  InvitationMedia _mediaWithKind(
    InvitationMedia media,
    InvitationMediaKind kind,
  ) {
    if (kind == media.kind) return media;
    return InvitationMedia(
      id: media.id,
      kind: kind,
      path: kind == InvitationMediaKind.video ? '' : media.path,
      thumbnailPath: kind == InvitationMediaKind.video ? '' : null,
      isWidthBigger: media.isWidthBigger,
      alignment: media.alignment,
    );
  }

  List<String> _splitLines(String value) {
    return value
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }
}
