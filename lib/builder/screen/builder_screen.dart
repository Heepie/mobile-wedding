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
  int _selectedSectionIndex = 0;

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
    final sections = _project.sections;
    final selected =
        sections[_selectedSectionIndex.clamp(0, sections.length - 1)];

    return Card(
      margin: const EdgeInsets.fromLTRB(0, 24, 24, 24),
      child: Row(
        children: [
          SizedBox(
            width: 180,
            child: ListView.builder(
              itemCount: sections.length,
              itemBuilder: (context, index) {
                final section = sections[index];
                return ListTile(
                  selected: index == _selectedSectionIndex,
                  title: Text(section.label),
                  subtitle: Text(section.enabled ? '표시' : '숨김'),
                  onTap: () => setState(() => _selectedSectionIndex = index),
                );
              },
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: _sectionEditor(selected)),
        ],
      ),
    );
  }

  Widget _sectionEditor(InvitationSection section) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                section.label,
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
        _endingEditor(),
        const Divider(height: 32),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('섹션 표시'),
          value: section.enabled,
          onChanged:
              (value) => _replaceSelectedSection(
                _copySection(section, enabled: value),
              ),
        ),
        Row(
          children: [
            OutlinedButton.icon(
              onPressed:
                  _selectedSectionIndex == 0 ? null : _moveSelectedSectionUp,
              icon: const Icon(Icons.arrow_upward),
              label: const Text('위로'),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed:
                  _selectedSectionIndex == _project.sections.length - 1
                      ? null
                      : _moveSelectedSectionDown,
              icon: const Icon(Icons.arrow_downward),
              label: const Text('아래로'),
            ),
          ],
        ),
        const Divider(height: 32),
        Text('메시지', style: Theme.of(context).textTheme.titleMedium),
        for (var i = 0; i < section.messages.length; i++)
          _messageEditor(section, i),
        TextButton.icon(
          onPressed: () => _addMessage(section),
          icon: const Icon(Icons.add),
          label: const Text('메시지 추가'),
        ),
        const Divider(height: 32),
        Text('추가 Content', style: Theme.of(context).textTheme.titleMedium),
        for (var i = 0; i < section.conversationItems.length; i++)
          _conversationItemEditor(section, i),
        TextButton.icon(
          onPressed: () => _addConversationItem(section),
          icon: const Icon(Icons.add_comment),
          label: const Text('Content 추가'),
        ),
        const Divider(height: 32),
        Text('이미지/영상', style: Theme.of(context).textTheme.titleMedium),
        for (var i = 0; i < section.media.length; i++) _mediaEditor(section, i),
        TextButton.icon(
          onPressed: () => _addMedia(section),
          icon: const Icon(Icons.add_photo_alternate),
          label: const Text('이미지 경로 추가'),
        ),
      ],
    );
  }

  Widget _announcementEditor() {
    return ExpansionTile(
      initiallyExpanded: true,
      tilePadding: EdgeInsets.zero,
      title: Text('첫 화면', style: Theme.of(context).textTheme.titleMedium),
      children: [
        TextFormField(
          key: const ValueKey('announcement_intro_image'),
          initialValue: _project.announcement.introImage,
          decoration: const InputDecoration(labelText: '첫 화면 이미지'),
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

  Widget _messageEditor(InvitationSection section, int index) {
    final message = section.messages[index];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${message.sender.name} · ${message.kind.name}'),
                ),
                IconButton(
                  tooltip: '삭제',
                  onPressed: () => _removeMessage(section, index),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            TextFormField(
              key: ValueKey('message_${message.id}'),
              initialValue: message.text,
              minLines: 1,
              maxLines: 4,
              decoration: const InputDecoration(labelText: '문구'),
              onChanged: (value) => _updateMessageText(section, index, value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mediaEditor(InvitationSection section, int index) {
    final media = section.media[index];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(media.kind.name)),
                TextButton.icon(
                  onPressed: () => _pickMediaFile(section, index),
                  icon: const Icon(Icons.upload_file),
                  label: const Text('업로드'),
                ),
                IconButton(
                  tooltip: '삭제',
                  onPressed: () => _removeMedia(section, index),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            TextFormField(
              key: ValueKey('media_${media.id}'),
              initialValue: media.path,
              decoration: const InputDecoration(labelText: '이미지/영상 경로'),
              onChanged: (value) => _updateMediaPath(section, index, value),
            ),
            _alignmentField(
              value: media.alignment,
              onChanged:
                  (value) => _updateMedia(
                    section,
                    index,
                    _copyMedia(media, alignment: value),
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _conversationItemEditor(InvitationSection section, int index) {
    final item = section.conversationItems[index];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(item.content.kind.name)),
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
                                child: Text(user.name),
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
                                child: Text(user.name),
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
                          child: Text(kind.name),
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
          initialValue: content.copyableTexts.join('\n'),
          minLines: 1,
          maxLines: 4,
          decoration: const InputDecoration(labelText: '항목'),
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
                  media.kind == InvitationMediaKind.video ? '영상 경로' : '이미지 경로',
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

  Widget _endingEditor() {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text('엔딩', style: Theme.of(context).textTheme.titleMedium),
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

  void _moveSelectedSectionUp() {
    final sections = [..._project.sections];
    final section = sections.removeAt(_selectedSectionIndex);
    sections.insert(_selectedSectionIndex - 1, section);
    setState(() {
      _project = _copyProject(sections: sections);
      _selectedSectionIndex -= 1;
    });
  }

  void _moveSelectedSectionDown() {
    final sections = [..._project.sections];
    final section = sections.removeAt(_selectedSectionIndex);
    sections.insert(_selectedSectionIndex + 1, section);
    setState(() {
      _project = _copyProject(sections: sections);
      _selectedSectionIndex += 1;
    });
  }

  void _replaceSelectedSection(InvitationSection section) {
    final sections = [..._project.sections];
    sections[_selectedSectionIndex] = section;
    setState(() => _project = _copyProject(sections: sections));
  }

  void _updateMessageText(InvitationSection section, int index, String text) {
    final messages = [...section.messages];
    final message = messages[index];
    messages[index] = InvitationMessage(
      id: message.id,
      sender: message.sender,
      kind: message.kind,
      text: text,
      delayMs: message.delayMs,
      typingBefore: message.typingBefore,
      typingDelayMs: message.typingDelayMs,
    );
    _replaceSelectedSection(_copySection(section, messages: messages));
  }

  void _addMessage(InvitationSection section) {
    _replaceSelectedSection(
      _copySection(
        section,
        messages: [
          ...section.messages,
          InvitationMessage(
            id: '${section.id}_message_${section.messages.length + 1}',
            sender: InvitationMessageSender.me,
            text: '새 메시지',
            delayMs: 1000,
          ),
        ],
      ),
    );
  }

  void _removeMessage(InvitationSection section, int index) {
    final messages = [...section.messages]..removeAt(index);
    _replaceSelectedSection(_copySection(section, messages: messages));
  }

  Future<void> _pickMediaFile(InvitationSection section, int index) async {
    final media = section.media[index];
    final previewPath = await _pickImageAsset(
      assetId: media.id,
      exportPathForName: (name) => _generatedAssetPath(section, index, name),
    );
    if (previewPath == null) return;
    _updateMediaPath(section, index, previewPath, keepUploadedAsset: true);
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

  String _generatedAssetPath(
    InvitationSection section,
    int index,
    String originalName,
  ) {
    final extension = _safeExtension(originalName);
    return 'assets/images/generated/${section.id}_${index + 1}$extension';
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

  void _updateMediaPath(
    InvitationSection section,
    int index,
    String path, {
    bool keepUploadedAsset = false,
  }) {
    final media = [...section.media];
    final current = media[index];
    if (!keepUploadedAsset) {
      _discardUploadedAsset(current.id);
    }
    media[index] = InvitationMedia(
      id: current.id,
      kind: current.kind,
      path: path,
      thumbnailPath: current.thumbnailPath,
      isWidthBigger: current.isWidthBigger,
      alignment: current.alignment,
    );
    _replaceSelectedSection(_copySection(section, media: media));
  }

  void _updateMedia(
    InvitationSection section,
    int index,
    InvitationMedia next, {
    bool keepUploadedAsset = false,
  }) {
    final media = [...section.media];
    final current = media[index];
    if (!keepUploadedAsset && current.path != next.path) {
      _discardUploadedAsset(current.id);
    }
    media[index] = next;
    _replaceSelectedSection(_copySection(section, media: media));
  }

  void _addMedia(InvitationSection section) {
    _replaceSelectedSection(
      _copySection(
        section,
        media: [
          ...section.media,
          InvitationMedia.localImage(
            id: '${section.id}_media_${section.media.length + 1}',
            path: 'assets/images/generated/new_image.jpg',
            isWidthBigger: true,
          ),
        ],
      ),
    );
  }

  void _removeMedia(InvitationSection section, int index) {
    _discardUploadedAsset(section.media[index].id);
    final media = [...section.media]..removeAt(index);
    _replaceSelectedSection(_copySection(section, media: media));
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
      _copyMedia(media, path: previewPath),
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
          dateVenue: _project.announcement.dateVenue,
        ),
      );
    });
  }

  void _updateEnding({String? message}) {
    setState(() {
      _project = _copyProject(
        ending: InvitationEnding(
          message: message ?? _project.ending.message,
          footerText: _project.ending.footerText,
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
    InvitationAnnouncement? announcement,
    InvitationShare? share,
    InvitationEnding? ending,
    List<InvitationSection>? sections,
  }) {
    return InvitationProject(
      schemaVersion: _project.schemaVersion,
      meta: _project.meta,
      announcement: announcement ?? _project.announcement,
      profile: _project.profile,
      share: share ?? _project.share,
      ending: ending ?? _project.ending,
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
    List<InvitationMedia>? media,
    Map<String, String>? fields,
  }) {
    return InvitationContentBlock(
      kind: content.kind,
      text: text ?? content.text,
      title: title ?? content.title,
      description: description ?? content.description,
      copyableTexts: copyableTexts ?? content.copyableTexts,
      media: media ?? content.media,
      fields: fields ?? content.fields,
    );
  }

  InvitationMedia _copyMedia(
    InvitationMedia media, {
    String? path,
    String? thumbnailPath,
    String? alignment,
  }) {
    return InvitationMedia(
      id: media.id,
      kind: media.kind,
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
