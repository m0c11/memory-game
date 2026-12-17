"""Vector artwork for the stage puppets and visual novel. Run offline with Python 3."""
from pathlib import Path

ASSETS = Path(__file__).resolve().parents[1] / 'assets'
HAIR = {
    'dasha': ('392032', '74402f', 'bf7850'),
    'marina': ('592331', 'af4c35', 'f19c5d'),
    'gleb': ('181725', '363040', '695665'),
    'mother': ('44303b', '836559', 'c5ab95'),
    'ensemble_a': ('39202a', '633231', 'a4583e'),
    'ensemble_b': ('1b1929', '312438', '664153'),
    'ensemble_c': ('6d3933', 'b9753e', 'f5c377'),
}
INK = '392434'


def color(c):
    if c == 'none':
        return c
    return 'url(#'+c[1:]+')' if c.startswith('@') else '#'+c


def path(d, fill, line='none', w=1, opacity=1):
    return f'<path d="{d}" fill="{color(fill)}" stroke="{color(line)}" stroke-width="{w}" opacity="{opacity}"/>\n'


def pen(d, c, w=1, opacity=1):
    return path(d, 'none', c, w, opacity)


def oval(x, y, rx, ry, c, opacity=1):
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{color(c)}" opacity="{opacity}"/>\n'


def group(transform, body):
    return f'<g transform="{transform}">\n{body}</g>\n'


def pair(body, width=200):
    return body + group(f'translate({width} 0) scale(-1 1)', body)


def gradient(name, colors, radial=False):
    mode = 'radialGradient' if radial else 'linearGradient'
    attrs = 'cx="34%" cy="38%" r="67%"' if radial else 'x1="0%" y1="0%" x2="95%" y2="35%"'
    result = f'<{mode} id="{name}" {attrs}>'
    for i, c in enumerate(colors):
        result += f'<stop offset="{i/(len(colors)-1):.3f}" stop-color="#{c}"/>'
    return result+f'</{mode}>\n'


def save(folder, name, size, body, who='dasha', coat=('fff9e9','e9e1d7','aca9b7')):
    dark, mid, light = HAIR[who]
    defs = (gradient('skin', ['fff0d6','ffceaa','eba181','bc7166'], True)
            +gradient('hair', [mid,light,mid,dark], True)
            +gradient('lock', [dark,mid,light,mid,dark])
            +gradient('coat', coat)+gradient('wool',['c29278','fff1ce','f1d9bc','b28981'])
            +gradient('gold',['a15b3c','fff1a7','e39850'])
            +gradient('denim',['1c1c30','494559','292638','171827']))
    w, h = size
    (folder/(name+'.svg')).write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" stroke-linejoin="round" stroke-linecap="round">\n'
        f'<defs>{defs}</defs>\n{body}</svg>\n')


def face(who, mood, stage=False, loose=False):
    dark, mid, light = HAIR[who]
    boy = who in ('gleb','ensemble_b')
    older = who == 'mother'
    bun = stage and not loose and who in ('dasha','ensemble_a')
    worried = mood == 'worried'
    smile = mood == 'smile'
    out = ''
    if bun:
        out += oval(93,26,32,25,'@hair')
        out += pen('M63 28Q76 4 106 8M75 26Q86 9 111 12',dark,2,.75)
        out += pen('M68 29Q89 18 115 30','@gold',5)
    out += path('M39 121Q11 46 69 29Q105 9 137 30Q186 41 160 123L142 152H57Z','@hair',dark,2)
    if stage and not (boy or bun):
        out += path('M39 69Q18 164 5 215Q48 235 99 211Q137 225 191 214Q169 165 166 62Z','@lock')
    out += path('M78 155L74 207Q101 226 127 207L121 153Z','@skin')
    out += path('M77 172L75 202Q107 194 123 180L121 160Z','a65249','none',1,.6)
    out += pair(path('M47 111Q26 94 34 121Q40 144 54 136Z','e29a7d','af5b53')
                +pen('M38 115Q39 110 44 120L43 128','ac5551',2))
    jaw = ('L153 142L145 163L116 186Q101 191 85 186L55 162L47 142' if boy
           else 'Q151 160 115 182Q100 192 85 182Q49 160 45 122')
    if older:
        jaw = 'Q155 157 120 181Q100 193 80 181Q44 159 45 122'
    elif who in ('marina','ensemble_a'):
        jaw = 'Q153 165 109 180Q100 183 91 180Q48 163 45 122'
    out += path('M44 120Q28 43 97 40Q169 40 155 120'+jaw+'Z','@skin','914d43',1.25)
    out += path('M44 119Q53 126 57 143Q70 167 88 177Q120 193 149 138Q138 165 112 182Q97 190 85 181Q49 159 44 119','ae4c43','none',1,.22)
    out += path('M42 113Q79 94 114 66Q127 85 151 93L156 128L164 65L109 32L43 67Z','af5148','none',1,.32)
    iris = '496056' if who in ('dasha','mother','ensemble_c') else ('485774' if boy else '88472f')
    eye = oval(69,133,14,6,'e96858',.19)
    eye += path('M55 114Q67 100 86 114Q69 109 55 114','a35048','none',1,.48)
    eye += path('M56 115Q69 103 85 115Q72 125 56 115','fff4dd')
    eye += oval(71,115,6.8,6.7,INK)+oval(71,115,5.9,6,iris)+oval(71,114,3.8,4.4,'231b28')
    eye += oval(69,112,1.9,1.75,'fffdf6')+oval(74,118,1,.75,'ffd69c')
    eye += path('M52 110Q56 113 59 111Q73 103 86 115Q72 106 57 116Z',INK)
    eye += pen('M58 115Q71 104 85 115',INK,1.65)
    eye += pen('M61 119Q67 122 73 121','ae5645',.85)
    if not boy:
        eye += pen('M57 114L53 114M60 112L56 109',INK,1.35)
    if older:
        eye += pen('M55 118L50 120M60 123Q67 128 77 125M79 143Q74 147 74 152','af665a',1)
    brow = ('M52 105Q56 99 68 98Q82 96 87 90L86 96Q79 101 66 101Z' if worried
            else 'M51 102Q59 92 69 94L87 99L84 103Q65 94 51 102Z')
    eye += path(brow,dark,dark,1.6 if boy else .6)
    if boy:
        eye = group('translate(4 23) scale(.94 .80)',eye)
    elif older:
        eye = group('translate(3 16) scale(.94 .86)',eye)
    elif who=='marina':
        eye = group('rotate(5 70 115)',eye)
    elif who=='ensemble_a':
        eye = group('translate(9 9) scale(.91 .93)',eye)
    out += pair(eye)
    if boy:
        out += pen('M95 115L91 135L97 140','b46a57',1.25)
        out += path('M54 144L62 159L88 177L115 177L142 157L150 136L144 161L115 185L86 185L56 161Z','805256','none',1,.21)
    if older:
        out += pen('M89 87Q100 85 111 87M85 83Q100 81 115 83','bb725e',.7,.64)
    if who=='marina':
        for x,y in [(62,130),(69,128),(77,132),(58,135),(84,130),(73,136)]:
            out += pair(oval(x,y,1,1,'b36142',.78))
    out += path('M99 117Q96 130 91 135L99 140L108 136L99 135Z','c56e5b','none',1,.6)
    out += pen('M93 137Q97 137 99 139M104 138L108 136','a65950',1.4)
    out += oval(100,133,3,2,'ffedc8',.86)
    out += oval(100,165,10,2,'a54f49',.22)
    lip = 'bc6459' if boy else 'b54c51'
    if boy:
        if smile:
            out += path('M76 151Q101 156 124 148Q99 168 76 151','fff1db','834239',1.5)
        else:
            out += pen('M82 157Q100 152 119 157' if worried else 'M80 152Q99 158 120 151','763936',2)
            out += pen('M93 158L107 158','c87963',1.6)
    elif smile:
        out += path('M77 150Q89 151 96 150L101 151L106 150L123 148Q102 177 77 150',lip)
        out += path('M79 151Q101 155 121 149Q102 167 79 151','fff5e3','8f4343',.9)
        out += pen('M76 152L78 149M122 148L124 150','ae6254',1.45)
    else:
        curve = 'M83 158Q100 151 117 158' if worried else 'M81 153Q100 160 119 152'
        out += path(curve+'Q101 169 83 156','db776e')
        out += path(curve+'L106 151L100 152L95 151Z',lip)
        out += pen(curve,'783742',1.6)
        out += pen('M96 159L102 159','ffd1ad',1.45)
    if who == 'gleb':
        out += pair(path('M46 107Q68 103 91 108Q95 135 68 131Q48 132 46 107Z','none','252333',3)
                    +pen('M45 109L39 108M91 111L100 110','262432',3)
                    +pen('M53 112L60 108M55 117L65 109','fffcdb',2,.57))
    if boy:
        out += path('M42 116Q22 90 32 64L24 69Q43 27 68 30L61 21Q100 6 129 27Q185 32 157 118L148 85L130 66L128 83L110 70Q79 90 57 87L71 77L48 83Z','@hair',dark,2)
        out += pen('M41 66Q78 69 110 35M65 76Q96 69 116 47M122 39Q151 42 160 77',light,2.4)
        out += pen('M39 78Q69 79 101 51M55 46Q66 48 78 39M145 58L154 81',dark,2)
    else:
        out += path('M43 122Q10 51 64 32Q97 14 120 29Q177 32 156 120L145 84Q128 80 114 56Q90 87 49 98Z','@hair',dark,1.7)
        out += path('M42 101Q76 78 104 45Q86 81 42 101M121 39Q130 63 155 76Q125 67 121 39',mid)
        out += pen('M40 89Q90 58 100 36M44 74Q68 64 78 50M122 40Q149 47 157 73',light,2.4)
        out += pen('M45 96Q98 67 114 44M130 42Q116 30 103 40M116 45Q124 72 146 81',dark,1.4)
        out += pen('M48 62Q64 41 86 38M136 42L146 50','ffe2b1',1.6,.65)
        if older:
            out += pair(path('M38 81Q20 110 32 148Q40 174 19 186Q59 192 53 161Q26 113 38 81','@lock')
                        +pen('M34 93Q29 115 42 152Q49 173 35 181',light,1.8))
            out += path('M36 87Q42 20 106 23Q162 22 161 86Q123 77 101 47Q78 83 36 87','@hair')
            out += pen('M39 81Q68 77 100 39Q121 69 151 76M43 66Q65 67 85 39M115 33Q138 40 158 65',light,2.4)
            out += pair(pen('M43 103Q33 74 49 58M48 89Q39 77 58 55','dbc7ac',2)+oval(41,140,4,8,'@gold'))
        elif who=='dasha':
            out += pen('M34 89Q30 47 76 31Q102 21 128 33','@wool',5)
            out += pair(oval(41,136,3,4,'@gold'))
        if not (bun or older):
            out += pair(path('M41 87Q36 138 28 178Q18 212 14 215Q50 209 44 161Q39 129 47 98Z','@lock')
                        +pen('M41 102Q29 133 36 167Q42 196 23 212',light,1.5))
    return out


def novel():
    folder = ASSETS/'last_december'
    outfits = [('dasha','blue',('436588','294562','15233b')),
               ('dasha','cream',('ffedd0','ecdbbc','bd9281')),
               ('gleb','default',('404f67','26354d','111830')),
               ('mother','default',('a0bcb2','6f8f86','415d60'))]
    for who, suit, palette in outfits:
        back = ''
        if who != 'gleb':
            back = path('M82 201Q59 50 193 50Q336 40 315 227Q310 333 353 410Q299 474 56 411Q88 305 82 201','@lock')
        if who=='mother':
            back = path('M79 209Q64 38 191 35Q323 25 316 230Q321 281 351 324Q315 361 255 340L150 340Q96 357 50 322Q82 282 79 209','@lock')
        width = 1.83 if who=='gleb' else 1.76
        body = path('M30 650L42 421Q43 372 98 352L155 324L246 324L306 352Q360 370 361 430L375 650Z','@coat',INK,2)
        body += pair(path('M79 409Q105 466 104 561L113 650H69Q83 624 77 592L49 598L82 582Q94 549 79 409','311e39','none',1,.21)
                     +pen('M96 552Q100 480 78 407M51 612L85 599','ffebc5',2,.42),400)
        front = ''
        if suit == 'cream':
            for x in range(120,290,24):
                for y in range(406,642,27):
                    front += pen(f'M{x-7} {y}q0 11 7 15q8 -5 7 -15m-14 10q0 10 7 14q8 -5 7 -14','a37366',2,.35)
        elif who=='mother':
            front += pair(path('M146 322Q149 404 200 474L200 538Q110 403 118 337Z','bcd2bc')
                          +pen('M134 337Q128 381 200 505','608079',2),400)
            front += pen('M200 494V650','374c51',5)
            for y in [521,571,621]:
                front += oval(213,y,8,8,'@gold')
            front += pen('M154 360Q200 458 246 360','@gold',3)+oval(200,414,9,13,'@gold')
        else:
            front += path('M126 339L200 519L272 332Z','@wool')
            front += pair(path('M142 304L78 387L120 396L93 423L200 574L200 494Z','@coat','162335',2.2)
                          +pen('M139 325L91 382L132 391L103 425L189 546','8597aa',2)
                          +pen('M103 592L157 567','19283e',8),400)
            front += pen('M200 550V650','152239',4)
            for y in [565,627]:
                front += oval(220,y,10,10,'152239')+oval(219,y-2,7,7,'@gold')
        if who=='dasha':
            front += path('M139 315Q188 335 261 314L264 375Q203 416 136 372Z','@wool','a3705c',2)
            for x in range(146,262,10):
                yy = int(329-(x-200)**2/255)
                front += pen(f'M{x} {yy+5}l-1 48','b58377',2,.57)
            front += pen('M144 326Q200 349 257 325','fff0cd',3)
        if who=='gleb':
            front += path('M140 315L202 357L260 311L274 385L215 379L198 426L178 382L128 391Z','8ea2b0',INK,2)
            front += path('M197 358L208 357L219 389L198 428L178 379Z','922e40')
            front += pen('M138 373L170 366L194 357M214 359L267 370','445971',2)
        for mood in ('soft','smile','worried'):
            head = group(f'translate({200-width*100} -5) scale({width} 1.73)',face(who,mood))
            save(folder,f'{who}_{suit}_{mood}',(400,650),back+body+head+front,who,palette)


def stage():
    folder = ASSETS/'studvesna/characters'
    for name in HAIR:
        if name=='mother':
            continue
        art = group('translate(13 17) scale(.53 .54)',face(name,'soft',True))
        save(folder,name+'_head',(132,148),art,name)
    rehearsal = group('translate(13 17) scale(.53 .54)',face('dasha','soft',True,loose=True))
    save(folder,'dasha_rehearsal',(132,148),rehearsal)
    for costume in [False, True]:
        cloth = ('656478','36354a','18192a') if costume else ('fff8db','ede3d9','aaa4ac')
        edge = '171522' if costume else '9c8079'
        suffix = '_stage' if costume else ''
        shirt = path('M15 27L50 6L94 6L129 27Q122 77 111 101L123 157Q72 179 21 157L33 101Z','@coat',edge,2)
        shirt += path('M48 9L72 66L96 9Z','fff3db')
        shirt += pair(path('M48 3L29 37L43 38L37 48L72 99L72 62Z','@coat',edge,1.8)
                      +pen('M44 76L51 110L40 156M33 123L54 117',edge,2)
                      +pen('M45 6L34 33L48 35L42 47L66 82','f1d8bf',1.25,.72),144)
        shirt += pen('M72 92V162',edge,1.8)
        for y in [98,117,136]:
            shirt += oval(77,y,3,3,'@gold')
        save(folder,'torso'+suffix,(144,176),shirt,coat=cloth)
        arm = path('M20 115L39 115L46 134Q48 145 42 143L38 135L39 150Q36 158 24 154L18 144Z','@skin','ab6358',1.7)
        arm += pen('M25 153L24 143M30 154L29 144M35 153L34 144','ba715c',1)
        arm += path('M13 18Q22 -7 49 9L48 57L52 76L43 127L15 125L10 75L14 56Z','@coat',edge,2)
        arm += pen('M14 68L38 74L16 78M16 116L44 118',edge,2)
        arm += oval(22,120,2,2,'@gold')
        save(folder,'arm'+suffix,(62,160),arm,coat=cloth)
    legs = path('M12 3L58 3L54 73L56 80L48 148L17 148L12 87Z','@denim','171423',2)
    legs += pen('M33 14L32 69L27 136M14 82L42 78M18 132L45 137','89849c',1.7,.54)
    legs += path('M16 144L49 143Q48 153 61 158Q67 161 63 170L12 170Z','171724','171423',2)
    legs += pen('M15 166H62M39 154L51 151M43 158L55 155','94857e',2)
    save(folder,'leg',(68,174),legs)
    save(folder,'bow',(100,52),path('M6 4L47 18L94 4L92 48L50 34L8 48Z','@wool',INK,2)
         +pen('M18 21L50 28L82 21','ac8780',3)+oval(50,26,11,14,'@wool'))
    save(folder,'scarf',(102,126),path('M4 13L88 2L97 18L57 34L77 121L45 99L20 39Z','@denim','110f20',3)
         +pen('M12 14L70 9M24 28L54 91M43 29L70 110','82758a',2)
         +oval(37,27,17,13,'@denim'))


if __name__ == '__main__':
    stage()
    novel()
