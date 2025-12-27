import 'package:flutter/material.dart';
import 'package:backend/data/local/db_helper.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> notes = [];
  final DbHelper db = DbHelper.getInstance; // FIX: no late variable

  @override
  void initState() {
    super.initState();
    loadNotes();
  }

  Future<void> loadNotes() async {
    final data = await db.getAllNotes();
    if (mounted) setState(() => notes = data);
  }

  void openSheet({Map<String, dynamic>? note}) async {
    bool? changed = await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => NoteSheet(db: db, note: note),
    );

    if (changed == true) loadNotes();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Notes")),

      body: notes.isEmpty
          ? const Center(child: Text("No Notes Yet"))
          : ListView.builder(
        itemCount: notes.length,
        itemBuilder: (_, i) {
          final n = notes[i];

          return ListTile(
            leading: Text("${n[DbHelper.COLUMN_NOTE_SNO]}"),
            title: Text(n[DbHelper.COLUMN_NOTE_TITLE]),
            subtitle: Text(n[DbHelper.COLUMN_NOTE_DESC]),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => openSheet(note: n),
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () async {
                    await db.deleteNote(
                      sno: n[DbHelper.COLUMN_NOTE_SNO],
                    );
                    loadNotes();
                  },
                ),
              ],
            ),
          );
        },
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () => openSheet(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

// -------------------------------------------------
// ADD / EDIT BOTTOM SHEET
// -------------------------------------------------

class NoteSheet extends StatefulWidget {
  final DbHelper db;
  final Map<String, dynamic>? note;

  const NoteSheet({super.key, required this.db, this.note});

  @override
  State<NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<NoteSheet> {
  final titleCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  String errorMsg = "";

  @override
  void initState() {
    super.initState();
    if (widget.note != null) {
      titleCtrl.text = widget.note![DbHelper.COLUMN_NOTE_TITLE];
      descCtrl.text = widget.note![DbHelper.COLUMN_NOTE_DESC];
    }
  }

  Future<void> save() async {
    final title = titleCtrl.text.trim();
    final desc = descCtrl.text.trim();

    if (title.isEmpty || desc.isEmpty) {
      setState(() => errorMsg = "Both fields required");
      return;
    }

    if (widget.note == null) {
      await widget.db.addNote(mTitle: title, mDesc: desc);
    } else {
      await widget.db.updateNote(
        sno: widget.note![DbHelper.COLUMN_NOTE_SNO],
        mTitle: title,
        mDesc: desc,
      );
    }

    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final isUpdate = widget.note != null;

    return Padding(
      padding: EdgeInsets.only(
        left: 15,
        right: 15,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(isUpdate ? "Update Note" : "Add Note",
              style:
              const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),

          const SizedBox(height: 10),

          TextField(
            controller: titleCtrl,
            decoration: const InputDecoration(labelText: "Title"),
          ),

          const SizedBox(height: 10),

          TextField(
            controller: descCtrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: "Description"),
          ),

          const SizedBox(height: 10),

          if (errorMsg.isNotEmpty)
            Text(errorMsg, style: const TextStyle(color: Colors.red)),

          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: save,
                  child: Text(isUpdate ? "Update" : "Add"),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text("Cancel"),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
