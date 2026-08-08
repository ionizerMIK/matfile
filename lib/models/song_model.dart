class SongModel {
  final int id;
  final String data;
  final String title;
  final String? artist;
  final String? album;
  final int size;
  final String displayName;
  final String displayNameWOExt;
  final int? dateAdded;
  final int? dateModified;

  SongModel(Map<dynamic, dynamic> map)
      : id = (map['_id'] ?? map['id'] ?? 0) as int,
        data = (map['_data'] ?? map['data'] ?? '') as String,
        title = (map['title'] ?? '') as String,
        artist = map['artist'] as String?,
        album = map['album'] as String?,
        size = (map['size'] ?? 0) as int,
        displayName = (map['display_name'] ?? map['displayName'] ?? '') as String,
        displayNameWOExt = (map['display_name_wo_ext'] ?? map['displayNameWOExt'] ?? '') as String,
        dateAdded = (map['date_added'] ?? map['dateAdded']) as int?,
        dateModified = (map['date_modified'] ?? map['dateModified']) as int?;

  Map<String, dynamic> get getMap => {
        '_id': id,
        '_data': data,
        'title': title,
        'artist': artist,
        'album': album,
        'size': size,
        'display_name': displayName,
        'display_name_wo_ext': displayNameWOExt,
        'date_added': dateAdded,
        'date_modified': dateModified,
      };
}
