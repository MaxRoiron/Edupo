/// SVG drawings available for the desk (files in `assets/game/decor/`).
enum DeskObject {
  ballot('ballot'),
  codeBook('code_book'),
  constitution('constitution'),
  flyer('flyer'),
  folder('folder'),
  paperclip('paperclip'),
  pen('pen'),
  poster('poster'),
  sheet('sheet'),
  stamp('stamp'),
  stickyNote('sticky_note');

  const DeskObject(this._file);
  final String _file;
  String get asset => 'assets/game/decor/$_file.svg';
}

/// One object laid on the desk.
///
/// [x] / [y] are the object's centre as a fraction of the screen (0..1);
/// values near or beyond 0/1 push it over the edge so the frame crops it.
/// [size] is the drawing width as a fraction of the screen's short side
/// (capped, so tablets keep the same look).
class DeskItem {
  const DeskItem(
    this.object, {
    required this.x,
    required this.y,
    required this.size,
    this.rotation = 0,
    this.opacity = 1,
  });
  final DeskObject object;
  final double x, y, size, rotation, opacity;
}

/// Per-screen compositions. Keep the centre (x 0.2–0.8, y 0.2–0.8) free.
abstract final class DeskLayouts {
  static const home = <DeskItem>[
    DeskItem(DeskObject.folder, x: .08, y: .03, size: .62, rotation: -.28),
    DeskItem(DeskObject.stickyNote, x: .97, y: .1, size: .32, rotation: .3),
    DeskItem(DeskObject.pen, x: .02, y: .5, size: .1, rotation: .35),
    DeskItem(DeskObject.stamp, x: .99, y: .56, size: .24, rotation: -.2),
    DeskItem(DeskObject.sheet, x: .06, y: .97, size: .46, rotation: .22),
    DeskItem(DeskObject.constitution, x: .93, y: .98, size: .38, rotation: -.3),
    DeskItem(DeskObject.paperclip, x: .6, y: -.01, size: .09, rotation: .4),
  ];

  static const selection = <DeskItem>[
    DeskItem(DeskObject.codeBook, x: .96, y: .02, size: .42, rotation: .3),
    DeskItem(DeskObject.paperclip, x: .02, y: .14, size: .09, rotation: -.3),
    DeskItem(DeskObject.ballot, x: .0, y: .62, size: .3, rotation: -.2),
    DeskItem(DeskObject.pen, x: 1.0, y: .5, size: .1, rotation: -.4),
    DeskItem(DeskObject.poster, x: .94, y: .97, size: .4, rotation: .2),
    DeskItem(DeskObject.stamp, x: .04, y: 1.0, size: .24, rotation: .25),
  ];

  static const play = <DeskItem>[
    DeskItem(DeskObject.flyer, x: .0, y: .04, size: .36, rotation: -.3),
    DeskItem(DeskObject.stickyNote, x: .98, y: .5, size: .28, rotation: .25),
    DeskItem(DeskObject.sheet, x: .02, y: .92, size: .42, rotation: .3),
    DeskItem(DeskObject.stamp, x: .92, y: .99, size: .24, rotation: -.25),
    DeskItem(DeskObject.paperclip, x: .94, y: .06, size: .09, rotation: .3),
  ];
}
