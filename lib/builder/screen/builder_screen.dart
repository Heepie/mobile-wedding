import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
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
          ],
        ),
      ),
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
    final result = await FilePicker.pickFiles(
      type: FileType.image,
      withData: true,
    );
    final file = result?.files.single;
    final bytes = file?.bytes;
    if (file == null || bytes == null) return;

    final media = section.media[index];
    _discardUploadedAsset(media.id);

    final uploadBytes = Uint8List.fromList(bytes);
    final exportPath = _generatedAssetPath(section, index, file.name);
    final previewPath = createUploadPreviewUrl(
      uploadBytes,
      _mimeTypeForFileName(file.name),
    );
    _uploadedAssets[media.id] = UploadedAsset(
      mediaId: media.id,
      originalName: file.name,
      exportPath: exportPath,
      previewPath: previewPath,
      bytes: uploadBytes,
    );
    _updateMediaPath(section, index, previewPath, keepUploadedAsset: true);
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

  void _discardUploadedAsset(String mediaId) {
    final removed = _uploadedAssets.remove(mediaId);
    if (removed != null) {
      revokeUploadPreviewUrl(removed.previewPath);
    }
  }

  void _updateShare({String? ogTitle, String? ogDescription, String? ogImage}) {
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
    InvitationShare? share,
    List<InvitationSection>? sections,
  }) {
    return InvitationProject(
      schemaVersion: _project.schemaVersion,
      meta: _project.meta,
      announcement: _project.announcement,
      profile: _project.profile,
      share: share ?? _project.share,
      ending: _project.ending,
      sections: sections ?? _project.sections,
    );
  }

  InvitationSection _copySection(
    InvitationSection section, {
    bool? enabled,
    List<InvitationMessage>? messages,
    List<InvitationMedia>? media,
  }) {
    return InvitationSection(
      id: section.id,
      kind: section.kind,
      label: section.label,
      enabled: enabled ?? section.enabled,
      messages: messages ?? section.messages,
      media: media ?? section.media,
      fields: section.fields,
      accountGroups: section.accountGroups,
    );
  }
}
