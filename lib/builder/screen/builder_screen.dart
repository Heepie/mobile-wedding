import 'dart:typed_data';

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
      appBar: AppBar(title: const Text('청첩장 빌더'), centerTitle: false),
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
            child: Center(child: BuilderMobilePreview(project: _project)),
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
              ExportButton(
                project: _project,
                uploadedAssets: _uploadedAssets.values,
              ),
            ],
          ),
          const Divider(height: 32),
          _announcementEditor(),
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
          key: const ValueKey('app_title'),
          initialValue: _project.meta.appTitle,
          decoration: const InputDecoration(labelText: '앱 제목'),
          onChanged: (value) => _updateMeta(appTitle: value),
        ),
        TextFormField(
          key: const ValueKey('announcement_date_venue'),
          initialValue: _project.announcement.dateVenue,
          decoration: const InputDecoration(labelText: '날짜/장소 안내'),
          onChanged: (value) => _updateAnnouncement(dateVenue: value),
        ),
        TextFormField(
          key: const ValueKey('announcement_intro_image'),
          initialValue: _project.announcement.introImage,
          decoration: const InputDecoration(labelText: '대표 이미지 경로'),
          onChanged: (value) => _updateAnnouncement(introImage: value),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _pickAnnouncementImage,
            icon: const Icon(Icons.upload_file),
            label: const Text('첫 화면 이미지 업로드'),
          ),
        ),
      ],
    );
  }

  Widget _contentSectionEditor() {
    final section = _contentSection;
    return _sectionCard(
      title: 'Content 섹션',
      icon: Icons.view_agenda_outlined,
      color: const Color(0xFFFFF4E2),
      trailing: FilledButton.icon(
        onPressed: () => _addConversationItem(section),
        icon: const Icon(Icons.add),
        label: const Text('Content 추가'),
      ),
      children: [
        if (section.conversationItems.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('표시할 Content가 없습니다.'),
          )
        else
          for (var i = 0; i < section.conversationItems.length; i++)
            _conversationItemEditor(section, i),
      ],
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

  Widget _conversationItemEditor(InvitationSection section, int index) {
    final item = section.conversationItems[index];
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(top: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Content ${index + 1} · ${_contentTypeLabel(item.content.kind)}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: '삭제',
                  onPressed: () => _removeConversationItem(section, index),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<InvitationConversationUser>(
                    value: item.from,
                    decoration: const InputDecoration(labelText: 'from'),
                    items:
                        InvitationConversationUser.values
                            .map(
                              (user) => DropdownMenuItem(
                                value: user,
                                child: Text(_userLabel(user)),
                              ),
                            )
                            .toList(),
                    onChanged:
                        (value) => _updateConversationItem(
                          section,
                          index,
                          from: value,
                        ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<InvitationConversationUser>(
                    value: item.to,
                    decoration: const InputDecoration(labelText: 'to'),
                    items:
                        InvitationConversationUser.values
                            .map(
                              (user) => DropdownMenuItem(
                                value: user,
                                child: Text(_userLabel(user)),
                              ),
                            )
                            .toList(),
                    onChanged:
                        (value) =>
                            _updateConversationItem(section, index, to: value),
                  ),
                ),
              ],
            ),
            DropdownButtonFormField<InvitationContentKind>(
              value: item.content.kind,
              decoration: const InputDecoration(labelText: 'content'),
              items:
                  InvitationContentKind.values
                      .map(
                        (kind) => DropdownMenuItem(
                          value: kind,
                          child: Text(_contentTypeLabel(kind)),
                        ),
                      )
                      .toList(),
              onChanged:
                  (value) => _updateConversationContent(
                    section,
                    index,
                    _defaultContentForItem(value ?? item.content.kind, item.id),
                  ),
            ),
            _contentEditor(section, index, item.content),
          ],
        ),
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
      children: [
        for (var i = 0; i < content.media.length; i++)
          _contentMediaEditor(section, itemIndex, content, i),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _addContentMedia(section, itemIndex, content),
            icon: const Icon(Icons.add_photo_alternate),
            label: const Text('이미지 추가'),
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
    int mediaIndex,
  ) {
    final media = content.media[mediaIndex];
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<InvitationMediaKind>(
                  value: media.kind,
                  decoration: const InputDecoration(labelText: '타입'),
                  items: const [
                    DropdownMenuItem(
                      value: InvitationMediaKind.localImage,
                      child: Text('이미지'),
                    ),
                    DropdownMenuItem(
                      value: InvitationMediaKind.remoteImage,
                      child: Text('원격 이미지'),
                    ),
                    DropdownMenuItem(
                      value: InvitationMediaKind.video,
                      child: Text('비디오'),
                    ),
                  ],
                  onChanged:
                      (value) => _replaceContentMedia(
                        section,
                        itemIndex,
                        content,
                        mediaIndex,
                        _mediaWithKind(media, value ?? media.kind),
                      ),
                ),
              ),
              IconButton(
                tooltip: '업로드',
                onPressed:
                    media.kind == InvitationMediaKind.video
                        ? null
                        : () => _pickContentMediaFile(
                          section,
                          itemIndex,
                          content,
                          mediaIndex,
                        ),
                icon: const Icon(Icons.upload_file),
              ),
              IconButton(
                tooltip: '삭제',
                onPressed:
                    () => _removeContentMedia(
                      section,
                      itemIndex,
                      content,
                      mediaIndex,
                    ),
                icon: const Icon(Icons.delete_outline),
              ),
              SizedBox(
                width: 128,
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
          TextFormField(
            key: ValueKey('content_media_${media.id}_${media.kind.name}'),
            initialValue: media.path,
            decoration: InputDecoration(
              labelText:
                  media.kind == InvitationMediaKind.video
                      ? '영상 경로'
                      : media.kind == InvitationMediaKind.remoteImage
                      ? '이미지 URL'
                      : '이미지 경로',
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
          if (media.kind == InvitationMediaKind.video)
            TextFormField(
              key: ValueKey('content_media_thumb_${media.id}'),
              initialValue: media.thumbnailPath ?? '',
              decoration: const InputDecoration(labelText: '썸네일 경로'),
              onChanged:
                  (value) => _replaceContentMedia(
                    section,
                    itemIndex,
                    content,
                    mediaIndex,
                    _copyMedia(media, thumbnailPath: value),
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

  String _userLabel(InvitationConversationUser user) {
    return switch (user) {
      InvitationConversationUser.me => '우리',
      InvitationConversationUser.you => '하객',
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
          Row(
            children: [
              Expanded(
                child: Text(
                  '링크 공유',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              ExportButton(
                project: _project,
                uploadedAssets: _uploadedAssets.values,
              ),
            ],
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
            decoration: const InputDecoration(labelText: '공유 이미지 URL/경로'),
            onChanged: (value) => _updateShare(ogImage: value),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _pickShareOgImage,
              icon: const Icon(Icons.upload_file),
              label: const Text('공유 이미지 업로드'),
            ),
          ),
        ],
      ),
    );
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
    _updateAnnouncement(introImage: previewPath, keepUploadedAsset: true);
  }

  Future<void> _pickShareOgImage() async {
    final previewPath = await _pickImageAsset(
      assetId: ProjectExporter.shareOgAssetId,
      exportPathForName:
          (name) => _generatedStandaloneAssetPath('share_og', name),
    );
    if (previewPath == null) return;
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

  void _addConversationItem(InvitationSection section) {
    final id = '${section.id}_content_${section.conversationItems.length + 1}';
    _replaceSelectedSection(
      _copySection(
        section,
        conversationItems: [
          ...section.conversationItems,
          InvitationConversationItem(
            id: id,
            content: _defaultContentForItem(InvitationContentKind.text, id),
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
    _replaceSelectedSection(_copySection(section, conversationItems: items));
  }

  void _updateConversationItem(
    InvitationSection section,
    int index, {
    InvitationConversationUser? from,
    InvitationConversationUser? to,
    int? delayMs,
  }) {
    final items = [...section.conversationItems];
    final item = items[index];
    items[index] = InvitationConversationItem(
      id: item.id,
      from: from ?? item.from,
      to: to ?? item.to,
      delayMs: delayMs ?? item.delayMs,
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
    int mediaIndex,
  ) async {
    final item = section.conversationItems[itemIndex];
    final media = content.media[mediaIndex];
    final previewPath = await _pickImageAsset(
      assetId: media.id,
      exportPathForName:
          (name) => _generatedContentAssetPath(section, item, mediaIndex, name),
    );
    if (previewPath == null) return;
    _replaceContentMedia(
      section,
      itemIndex,
      content,
      mediaIndex,
      _copyMedia(
        media,
        kind: InvitationMediaKind.localImage,
        path: previewPath,
        thumbnailPath: null,
      ),
      keepUploadedAsset: true,
    );
  }

  void _discardUploadedAsset(String mediaId) {
    final removed = _uploadedAssets.remove(mediaId);
    if (removed != null) {
      revokeUploadPreviewUrl(removed.previewPath);
    }
  }

  void _updateAnnouncement({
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
          introImage: introImage ?? _project.announcement.introImage,
          dateVenue: dateVenue ?? _project.announcement.dateVenue,
        ),
      );
    });
  }

  void _updateMeta({String? appTitle}) {
    setState(() {
      _project = _copyProject(
        meta: InvitationMeta(
          appTitle: appTitle ?? _project.meta.appTitle,
          nameCharacters: _project.meta.nameCharacters,
          senderDisplayName: _project.meta.senderDisplayName,
          typingGif: _project.meta.typingGif,
        ),
      );
    });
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
      profile: _project.profile,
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
      path:
          kind == InvitationMediaKind.video
              ? ''
              : kind == InvitationMediaKind.remoteImage
              ? 'https://example.com/image.jpg'
              : 'assets/images/generated/new_image.jpg',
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
