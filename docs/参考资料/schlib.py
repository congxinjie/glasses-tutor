import math
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon, Circle, Arc
from matplotlib import font_manager as fm

FP = '/home/congxinjie/.local/share/fonts/simsun.ttc'
FG = '#40FF5E'
FG2 = '#9BFFB0'
BG = 'black'


def zh(size):
    return fm.FontProperties(fname=FP, size=size)


class Sch:
    def __init__(self, xl, yl, figsize=(7.2, 4.6), dpi=170, title=None, note=None):
        self.fig, self.ax = plt.subplots(figsize=figsize, dpi=dpi)
        self.fig.patch.set_facecolor(BG)
        self.ax.set_facecolor(BG)
        self.ax.set_xlim(*xl)
        self.ax.set_ylim(*yl)
        self.ax.set_aspect('equal')
        self.ax.axis('off')
        if title:
            self.ax.set_title(title, color=FG, fontproperties=zh(15), pad=10)
        if note:
            self.fig.text(0.5, 0.02, note, color=FG2, fontproperties=zh(11), ha='center')

    # ---------- 基础 ----------
    def w(self, x1, y1, x2, y2, lw=2.0):
        self.ax.plot([x1, x2], [y1, y2], color=FG, lw=lw, solid_capstyle='round')

    def path(self, pts, lw=2.0):
        self.ax.plot([p[0] for p in pts], [p[1] for p in pts], color=FG, lw=lw,
                     solid_capstyle='round', solid_joinstyle='round')

    def dot(self, x, y, s=18):
        self.ax.plot([x], [y], 'o', color=FG, ms=s / 6 + 2)

    def txt(self, x, y, s, size=12, ha='center', va='center', color=FG):
        self.ax.text(x, y, s, color=color, fontproperties=zh(size), ha=ha, va=va)

    def gnd(self, x, y, label=None):
        self.w(x, y, x, y - 0.35, 1.8)
        for i, hw in enumerate([0.62, 0.4, 0.18]):
            yy = y - 0.35 - i * 0.28
            self.w(x - hw, yy, x + hw, yy, 1.6)
        if label:
            self.txt(x, y - 1.35, label, 10)

    # ---------- 元件（竖放） ----------
    def vlab(self, x, ym, label, side='r', size=11.5):
        """竖放元件的标签：旋转 90° 贴在元件旁，避免横向撞车"""
        dx = 0.42 if side == 'r' else -0.42
        self.ax.text(x + dx, ym, label, color=FG, fontproperties=zh(size),
                     rotation=90, ha='center', va='bottom' if side == 'r' else 'top')

    def res_v(self, x, yt, yb, label, side='r', n=5, h=1.6, amp=0.22, rot=True):
        ym = (yt + yb) / 2
        self.w(x, yt, x, ym + h / 2)
        self.w(x, ym - h / 2, x, yb)
        pts = [(x, ym + h / 2)]
        step = h / n
        for i in range(n):
            pts.append((x + (amp if i % 2 == 0 else -amp), ym + h / 2 - step * (i + 0.5)))
            pts.append((x, ym + h / 2 - step * (i + 1)))
        self.path(pts, 1.8)
        if rot:
            self.vlab(x, ym, label, side)
        else:
            dx = 0.45 if side == 'r' else -0.45
            self.txt(x + dx, ym, label, 12, ha='left' if side == 'r' else 'right')

    def cap_v(self, x, yt, yb, label, side='r', gap=0.22, plate=0.42, rot=True):
        ym = (yt + yb) / 2
        self.w(x, yt, x, ym + gap)
        self.w(x, ym - gap, x, yb)
        self.w(x - plate, ym + gap, x + plate, ym + gap, 2.2)
        self.w(x - plate, ym - gap, x + plate, ym - gap, 2.2)
        if rot:
            self.vlab(x, ym, label, side)
        else:
            dx = 0.5 if side == 'r' else -0.5
            self.txt(x + dx, ym, label, 12, ha='left' if side == 'r' else 'right')

    def ind_v(self, x, yt, yb, label, side='r', n=4, width=0.5, rot=True):
        h = (yt - yb)
        step = h / n
        for i in range(n):
            y0 = yt - i * step
            self.ax.add_patch(Arc((x + width / 2, y0 - step / 2), width, step,
                                  theta1=-90, theta2=90, color=FG, lw=1.9))
        if label:
            if rot:
                self.vlab(x + width, (yt + yb) / 2, label, side)
            else:
                dx = 0.55 if side == 'r' else -0.55
                self.txt(x + dx, (yt + yb) / 2, label, 12, ha='left' if side == 'r' else 'right')

    # ---------- 元件（横放） ----------
    def res_h(self, y, xl, xr, label, above=True, n=5, wlen=1.6, amp=0.22):
        xm = (xl + xr) / 2
        self.w(xl, y, xm - wlen / 2, y)
        self.w(xm + wlen / 2, y, xr, y)
        pts = [(xm - wlen / 2, y)]
        step = wlen / n
        for i in range(n):
            pts.append((xm - wlen / 2 + step * (i + 0.5), y + (amp if i % 2 == 0 else -amp)))
            pts.append((xm - wlen / 2 + step * (i + 1), y))
        self.path(pts, 1.8)
        self.txt(xm, y + (0.5 if above else -0.5), label, 12, va='bottom' if above else 'top')

    def cap_h(self, y, xl, xr, label, above=True, gap=0.22, plate=0.42):
        xm = (xl + xr) / 2
        self.w(xl, y, xm - gap, y)
        self.w(xm + gap, y, xr, y)
        self.w(xm - gap, y - plate, xm - gap, y + plate, 2.2)
        self.w(xm + gap, y - plate, xm + gap, y + plate, 2.2)
        self.txt(xm, y + (0.52 if above else -0.52), label, 12, va='bottom' if above else 'top')

    def ind_h(self, y, xl, xr, label, above=True, n=4, width=0.42):
        step = (xr - xl) / n
        for i in range(n):
            x0 = xl + i * step
            self.ax.add_patch(Arc((x0 + step / 2, y - width / 2), step, width,
                                  theta1=0, theta2=180, color=FG, lw=1.9))
        self.txt((xl + xr) / 2, y + (0.55 if above else -0.6), label, 12,
                 va='bottom' if above else 'top')

    # ---------- 有源器件 ----------
    def bjt(self, x, y, r=0.75, flip=False):
        """简化三极管：圆 + 基极横条 + 两条斜线；基极在左，集电极上右，发射极下右"""
        self.ax.add_patch(Circle((x, y), r, fill=False, ec=FG, lw=1.9))
        self.w(x - r - 0.75, y, x - 0.35, y)
        self.w(x - 0.35, y - 0.5, x - 0.35, y + 0.5, 2.6)
        self.w(x - 0.35, y + 0.35, x + 0.45, y + 0.55)
        self.w(x - 0.35, y - 0.35, x + 0.45, y - 0.55)
        self.w(x + 0.45, y + 0.55, x + 0.9, y + 0.55)   # 集电极引线
        self.w(x + 0.45, y - 0.55, x + 0.9, y - 0.55)   # 发射极引线
        return (x - r - 0.75, y), (x + 0.9, y + 0.55), (x + 0.9, y - 0.55)

    def csource_v(self, x, yt, yb, label, side='r', d=0.55, arrow_down=True):
        ym = (yt + yb) / 2
        self.w(x, yt, x, ym + d)
        self.w(x, ym - d, x, yb)
        self.ax.add_patch(Polygon([(x, ym + d), (x + d, ym), (x, ym - d), (x - d, ym)],
                                  closed=True, fill=False, ec=FG, lw=1.9))
        a, b = (ym + d * 0.55, ym - d * 0.55) if arrow_down else (ym - d * 0.55, ym + d * 0.55)
        self.ax.annotate('', xy=(x, b), xytext=(x, a),
                         arrowprops=dict(arrowstyle='-|>', color=FG, lw=1.5, shrinkA=0, shrinkB=0))
        dx = 0.85 if side == 'r' else -0.85
        self.txt(x + dx, ym, label, 12, ha='left' if side == 'r' else 'right')

    def source(self, x, y, r=0.55, label=''):
        self.ax.add_patch(Circle((x, y), r, fill=False, ec=FG, lw=1.9))
        t = [i * math.pi / 12 for i in range(-4, 5)]
        self.ax.plot([x + 0.3 * math.sin(v) for v in t], [y + 0.22 * math.cos(v) for v in t],
                     color=FG, lw=1.5)
        if label:
            self.txt(x - 0.9, y, label, 12, ha='right')

    def save(self, path):
        self.fig.tight_layout(pad=0.3)
        self.fig.savefig(path, facecolor=BG)
        plt.close(self.fig)
        print('saved', path)
