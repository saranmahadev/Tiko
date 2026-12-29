"""Writes the home screen widget layouts, colours and descriptions.

Run from the repository root: python3 tool/make_widgets.py
"""

from pathlib import Path

RES = Path('android/app/src/main/res')
NS = 'xmlns:android="http://schemas.android.com/apk/res/android"'

# name: light, dark
COLOURS = {
    'card': ('#FFFFFF', '#181818'),
    'ink': ('#111111', '#FFFFFF'),
    'muted': ('#666666', '#ABABAB'),
    'line': ('#EAEAEA', '#2E2E2E'),
    'soft': ('#F2F2F2', '#242424'),
    'hero': ('#111111', '#FFFFFF'),
    'on': ('#FFFFFF', '#111111'),
    'heromuted': ('#A3A3A3', '#666666'),
    'edge': ('#3D3D3D', '#D6D6D6'),
}


def write(path, text):
    file = RES / path
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_text('<?xml version="1.0" encoding="utf-8"?>\n' + text + '\n')


def a(**kw):
    """Attributes: w and h are the layout size."""
    out = []
    for k, v in kw.items():
        if k in ('w', 'h'):
            v = {'m': 'match_parent', 'c': 'wrap_content'}.get(v, f'{v}dp')
            k = {'w': 'layout_width', 'h': 'layout_height'}[k]
        out.append(f'android:{k}="{v}"')
    return ' '.join(out)


def el(tag, *children, root=False, **kw):
    head = f'<{tag} {NS + " " if root else ""}{a(**kw)}'
    if not children:
        return head + ' />'
    body = '\n'.join(children).replace('\n', '\n    ')
    return f'{head}>\n    {body}\n</{tag}>'


def text(size, colour='ink', bold=False, **kw):
    kw.setdefault('w', 'c')
    kw.setdefault('h', 'c')
    kw.update(textSize=f'{size}sp', textColor=f'@color/w_{colour}',
              includeFontPadding='false')
    if bold:
        kw['textStyle'] = 'bold'
    else:
        kw['fontFamily'] = 'sans-serif-medium'
    return el('TextView', **kw)


def line(size, colour='ink', bold=False, **kw):
    kw.update(maxLines=1, ellipsize='end')
    return text(size, colour, bold, **kw)


def image(src, size, tint=None, **kw):
    kw.setdefault('w', size)
    kw.setdefault('h', size)
    kw.update(src=f'@drawable/{src}', importantForAccessibility='no')
    if tint:
        kw['tint'] = f'@color/w_{tint}'
    return el('ImageView', **kw)


def button(ident, icon, size, background, tint, description, **kw):
    return el(
        'ImageView', id=f'@+id/{ident}', w=size, h=size,
        src=f'@drawable/{icon}', scaleType='center', tint=f'@color/w_{tint}',
        background=f'@drawable/{background}',
        contentDescription=f'@string/{description}', **kw)


def row(*children, **kw):
    kw.setdefault('w', 'm')
    kw.setdefault('h', 'c')
    return el('LinearLayout', *children, orientation='horizontal',
              gravity=kw.pop('gravity', 'center_vertical'), **kw)


def column(*children, **kw):
    kw.setdefault('w', 'm')
    kw.setdefault('h', 'c')
    return el('LinearLayout', *children, orientation='vertical', **kw)


def card(layout, *children, hero=False, pad=16, vertical=True):
    write(f'layout/{layout}.xml', el(
        'LinearLayout', *children, root=True, id='@+id/root', w='m', h='m',
        orientation='vertical' if vertical else 'horizontal',
        gravity='top' if vertical else 'center_vertical', padding=f'{pad}dp',
        background=f'@drawable/w_bg_{"hero" if hero else "card"}',
        clipToOutline='true'))


def shape(name, colour=None, radius=0, stroke=None, kind='rectangle'):
    body = []
    if kind == 'rectangle':
        body.append(f'<corners android:radius="{radius}dp" />')
    body.append(f'<solid android:color="{colour and "@color/w_" + colour or "#00000000"}" />')
    if stroke:
        body.append(f'<stroke android:width="{stroke[0]}dp" android:color="@color/w_{stroke[1]}" />')
    write(f'drawable/{name}.xml',
          f'<shape {NS} android:shape="{kind}">\n    ' + '\n    '.join(body) + '\n</shape>')


def vector(name, path, width=2.2):
    write(f'drawable/{name}.xml', f'''<vector {NS}
    android:width="24dp" android:height="24dp"
    android:viewportWidth="24" android:viewportHeight="24">
    <path android:pathData="{path}" android:strokeColor="#FF000000"
        android:strokeWidth="{width}" android:strokeLineCap="round"
        android:strokeLineJoin="round" />
</vector>''')


def colours():
    for folder, i in (('values', 0), ('values-night', 1)):
        body = '\n'.join(
            f'    <color name="w_{n}">{v[i]}</color>' for n, v in COLOURS.items())
        write(f'{folder}/widget_colors.xml', f'<resources>\n{body}\n</resources>')


def drawables():
    shape('w_bg_card', 'card', 28)
    shape('w_bg_hero', 'hero', 28)
    shape('w_btn_hero', 'hero', 15)
    shape('w_btn_on', 'on', 15)
    shape('w_btn_soft', 'soft', 14)
    shape('w_btn_edge', None, 15, (1.5, 'edge'))
    shape('w_circle', 'soft', kind='oval')
    shape('w_seg_on', 'ink', 3)
    shape('w_seg_off', 'line', 3)
    shape('w_bar', 'ink', 2)
    shape('w_bar_today', 'on', 2)
    shape('w_day_today', 'hero', 16)
    shape('w_open', None, stroke=(2, 'muted'), kind='oval')
    shape('w_open_strong', None, stroke=(2, 'ink'), kind='oval')
    write('drawable/w_done.xml', f'''<layer-list {NS}>
    <item>
        <shape android:shape="oval"><solid android:color="@color/w_ink" /></shape>
    </item>
    <item android:width="14dp" android:height="14dp" android:gravity="center">
        <vector android:width="14dp" android:height="14dp"
            android:viewportWidth="24" android:viewportHeight="24">
            <path android:pathData="M5,12.5 L9.5,17 L19,7" android:strokeColor="@color/w_card"
                android:strokeWidth="3.2" android:strokeLineCap="round"
                android:strokeLineJoin="round" />
        </vector>
    </item>
</layer-list>''')
    # A ring that fills clockwise from the top.
    ring = '''android:shape="ring" android:innerRadiusRatio="2.45"
            android:thicknessRatio="11"'''
    write('drawable/w_ring.xml', f'''<layer-list {NS}>
    <item android:id="@android:id/background">
        <shape {ring} android:useLevel="false">
            <solid android:color="@color/w_line" />
        </shape>
    </item>
    <item android:id="@android:id/progress">
        <rotate android:fromDegrees="270" android:toDegrees="270">
            <shape {ring} android:useLevel="true">
                <solid android:color="@color/w_ink" />
            </shape>
        </rotate>
    </item>
</layer-list>''')
    write('drawable/w_progress.xml', f'''<layer-list {NS}>
    <item android:id="@android:id/background">
        <shape><corners android:radius="3dp" /><solid android:color="@color/w_line" /></shape>
    </item>
    <item android:id="@android:id/progress">
        <clip>
            <shape><corners android:radius="3dp" /><solid android:color="@color/w_ink" /></shape>
        </clip>
    </item>
</layer-list>''')
    vector('w_ic_plus', 'M12,5 V19 M5,12 H19', 2.6)
    vector('w_ic_check', 'M5,12.5 L9.5,17 L19,7', 2.4)
    vector('w_ic_arrow', 'M5,12 H19 M13,6 L19,12 L13,18')
    vector('w_ic_bell', 'M6,16 V11 A6,6 0 0 1 18,11 V16 L20,18 H4 Z M10,21 H14', 2)
    vector('w_ic_lock', 'M6,11 H18 V20 H6 Z M8,11 V8 A4,4 0 0 1 16,8 V11', 2)


def message(ident):
    """The centred state shown when there is nothing to list."""
    return column(
        image('w_ic_check', 46, 'ink', id=f'@+id/{ident}_icon',
              background='@drawable/w_circle', scaleType='center'),
        text(17, bold=True, id=f'@+id/{ident}_title', gravity='center',
             layout_marginTop='10dp'),
        text(12, 'muted', id=f'@+id/{ident}_sub', gravity='center',
             layout_marginTop='5dp'),
        id=f'@+id/{ident}', h='m', gravity='center')


def task_list():
    return el(
        'FrameLayout',
        el('ListView', id='@+id/list', w='m', h='m', divider='@color/w_line',
           dividerHeight='1dp', scrollbars='none'),
        message('empty'),
        w='m', h='m')


def layouts():
    header_add = button('add', 'w_ic_plus', 44, 'w_btn_hero', 'on', 'add_task')
    card(
        'w_today',
        row(
            text(40, bold=True, id='@+id/day'),
            column(
                line(15, bold=True, id='@+id/weekday'),
                line(12, 'muted', id='@+id/sub', layout_marginTop='4dp'),
                w=0, layout_weight=1, layout_marginStart='12dp'),
            header_add, id='@+id/head'),
        row(id='@+id/segments', h=5, layout_marginTop='12dp',
            layout_marginBottom='6dp'),
        task_list(), pad=18)
    card(
        'w_list',
        row(
            column(
                line(18, bold=True, id='@+id/name'),
                line(12, 'muted', id='@+id/sub', layout_marginTop='4dp'),
                w=0, layout_weight=1),
            header_add, id='@+id/head'),
        el('ProgressBar', style='?android:attr/progressBarStyleHorizontal')
        .replace('android:style=', 'style=') if False else
        f'<ProgressBar style="?android:attr/progressBarStyleHorizontal" '
        f'{a(id="@+id/progress", w="m", h=6, progressDrawable="@drawable/w_progress", layout_marginTop="10dp", layout_marginBottom="6dp")} />',
        task_list(), pad=18)

    mark = lambda ident, src: image(src, 22, id=f'@+id/{ident}', layout_gravity='center')
    title = lambda ident, colour, bold=False: line(
        15, colour, bold, id=f'@+id/{ident}', w=0, layout_weight=1)
    write('layout/w_row.xml', row(
        el('FrameLayout',
           mark('open', 'w_open'), mark('strong', 'w_open_strong'), mark('done', 'w_done'),
           id='@+id/tick', w=40, h=44, contentDescription='@string/mark_done'),
        title('title', 'ink'), title('title_strong', 'ink', True),
        title('title_done', 'muted'),
        line(12, 'muted', True, id='@+id/meta', layout_marginStart='8dp'),
        id='@+id/row', h=44).replace('<LinearLayout ', f'<LinearLayout {NS} '))

    card('w_week', row(id='@+id/days', h='m', gravity='fill_vertical'), pad=12)
    for name, today in (('w_day', False), ('w_day_today', True)):
        fg = 'on' if today else 'ink'
        extra = dict(background='@drawable/w_day_today') if today else {}
        write(f'layout/{name}.xml', column(
            text(11, 'heromuted' if today else 'muted', True, id='@+id/letter'),
            column(id='@+id/bars', h=0, layout_weight=1, gravity='bottom|center_horizontal',
                   layout_marginTop='4dp', layout_marginBottom='8dp'),
            text(15, fg, True, id='@+id/number'),
            w=0, h='m', layout_weight=1, gravity='center_horizontal',
            paddingTop='8dp', paddingBottom='8dp', **extra)
            .replace('<LinearLayout ', f'<LinearLayout {NS} ', 1))
    for name, drawable in (('w_bar', 'w_bar'), ('w_bar_today', 'w_bar_today')):
        write(f'layout/{name}.xml', el(
            'ImageView', root=True, w=18, h=4, layout_marginTop='3dp',
            src=f'@drawable/{drawable}', scaleType='fitXY',
            importantForAccessibility='no'))
    for name in ('on', 'off'):
        write(f'layout/w_seg_{name}.xml', el(
            'ImageView', root=True, w=0, h=5, layout_weight=1,
            layout_marginEnd='4dp', src=f'@drawable/w_seg_{name}',
            scaleType='fitXY', importantForAccessibility='no'))

    card(
        'w_next',
        row(image('w_ic_bell', 14, 'heromuted', id='@+id/bell',
                  layout_marginEnd='6dp'),
            line(12, 'heromuted', True, id='@+id/time')),
        text(19, 'on', True, id='@+id/title', w='m', h=0, layout_weight=1,
             maxLines=3, ellipsize='end', layout_marginTop='8dp'),
        row(
            row(image('w_ic_check', 18, 'hero'),
                text(14, 'hero', True, text='@string/done', layout_marginStart='6dp'),
                id='@+id/finish', w=0, h=42, layout_weight=1, gravity='center',
                background='@drawable/w_btn_on'),
            button('open', 'w_ic_arrow', 42, 'w_btn_edge', 'on', 'open_tiko',
                   layout_marginStart='8dp'),
            id='@+id/buttons'),
        hero=True)

    card(
        'w_left',
        el(
            'FrameLayout',
            f'<ProgressBar style="?android:attr/progressBarStyleHorizontal" '
            f'{a(id="@+id/ring", w=124, h=124, max=100, indeterminate="false", progressDrawable="@drawable/w_ring", layout_gravity="center")} />',
            column(
                text(32, bold=True, id='@+id/number'),
                text(11, 'muted', id='@+id/label', layout_marginTop='4dp'),
                w='c', layout_gravity='center', gravity='center'),
            w='m', h='m'),
        pad=12)

    write('layout/w_quick.xml', row(
        button('add', 'w_ic_plus', 46, 'w_btn_hero', 'on', 'add_task'),
        line(16, 'muted', id='@+id/hint', text='@string/quick_hint', w=0,
             layout_weight=1, layout_marginStart='10dp'),
        text(13, bold=True, id='@+id/tomorrow', text='@string/tomorrow',
             h=40, gravity='center', paddingStart='14dp', paddingEnd='14dp',
             background='@drawable/w_btn_soft'),
        id='@+id/root', h='m', padding='14dp',
        background='@drawable/w_bg_card', clipToOutline='true')
        .replace('<LinearLayout ', f'<LinearLayout {NS} ', 1))

    card(
        'w_overdue',
        text(21, 'hero', True, id='@+id/count', w=46, h=46, gravity='center',
             background='@drawable/w_btn_on'),
        column(
            line(15, 'on', True, id='@+id/title'),
            line(12, 'heromuted', id='@+id/sub', layout_marginTop='4dp'),
            w=0, layout_weight=1, layout_marginStart='12dp'),
        text(13, 'on', True, id='@+id/move', text='@string/move_today', h=42,
             gravity='center', paddingStart='14dp', paddingEnd='14dp',
             background='@drawable/w_btn_edge'),
        hero=True, pad=14, vertical=False)

    write('layout/w_add.xml', el(
        'FrameLayout',
        image('w_ic_plus', 34, 'on', layout_gravity='center'),
        root=True, id='@+id/root', w='m', h='m',
        background='@drawable/w_bg_hero',
        contentDescription='@string/add_task'))


# name: cells wide, cells high, resizable
WIDGETS = {
    'today': (4, 3, True),
    'list': (4, 3, True),
    'week': (4, 2, True),
    'next': (2, 2, True),
    'left': (2, 2, True),
    'quick': (4, 1, True),
    'overdue': (4, 1, True),
    'add': (1, 1, False),
}


def infos():
    for name, (cw, ch, resizable) in WIDGETS.items():
        extra = {}
        if name == 'list':
            extra = dict(configure='dev.tiko.tiko.ListConfigActivity',
                         widgetFeatures='reconfigurable')
        write(f'xml/w_{name}_info.xml', el(
            'appwidget-provider', root=True,
            minWidth=f'{70 * cw - 30}dp', minHeight=f'{70 * ch - 30}dp',
            targetCellWidth=cw, targetCellHeight=ch,
            resizeMode='horizontal|vertical' if resizable else 'none',
            updatePeriodMillis=0, initialLayout=f'@layout/w_{name}',
            previewLayout=f'@layout/w_{name}',
            description=f'@string/widget_{name}_about',
            widgetCategory='home_screen|keyguard', **extra))


if __name__ == '__main__':
    colours()
    drawables()
    layouts()
    infos()
