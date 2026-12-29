import sys, os
sys.path.insert(0, '/home/congxinjie/通信电子线路')
from schlib import Sch, zh

OUT = '/home/congxinjie/通信电子线路/等效电路/'
os.makedirs(OUT, exist_ok=True)


def foot(s, lines):
    for i, t in enumerate(lines):
        s.fig.text(0.5, 0.075 - i * 0.055, t, color='#9BFFB0', fontproperties=zh(10), ha='center')


# ==================== A. 2025A 第三大题 图1 的交流等效电路 ====================
s = Sch((0, 27), (-0.6, 16), figsize=(12.4, 5.6), title='2025A 第三大题 图1 的交流等效电路')
G, TOP = 2.0, 11.0
s.w(0.8, G, 25.4, G, 2.2)
s.gnd(13.4, G)

s.source(1.5, 6.4, label='v_i')
s.w(1.5, 5.85, 1.5, G)
s.w(1.5, 6.95, 1.5, 8.0)
s.res_v(1.5, 10.6, 8.0, '', side='l')
s.txt(0.55, 9.3, "R_s'", 11.5, ha='right')
s.w(1.5, 10.6, 6.9, 10.6)
s.txt(3.3, 8.6, '（输入变压器', 9)
s.txt(3.3, 7.9, '  折算到次级）', 9)

b, c, e = s.bjt(8.6, 10.6)
s.txt(8.6, 11.8, 'VT', 11)

s.dot(4.8, 10.6)
s.res_v(4.8, 10.6, G, '', side='l')
s.txt(4.8, 12.3, 'Rb', 11)
s.txt(2.0, 11.0, '（可略）', 9)

s.path([(e[0], e[1]), (10.1, 10.05), (10.1, 9.0)])
s.w(10.1, 9.0, 10.1, G)
s.txt(10.55, 6.0, 'e', 12, ha='left')
s.txt(10.55, 5.2, '(C_e短路)', 9, ha='left')

s.w(9.5, 11.15, 11.4, 11.15)
s.w(11.4, 11.15, 11.4, TOP)
s.dot(11.4, TOP)
s.res_v(11.4, TOP, G, '', side='r')
s.txt(11.4, 12.3, 'Rc', 11)

s.w(11.4, TOP, 14.2, TOP)
s.dot(14.2, TOP)
s.txt(14.2, 12.9, 'A', 12)
s.res_v(14.2, TOP, G, '', side='r')
s.txt(14.2, 12.3, 'Ro 50', 11)

s.w(14.2, TOP, 17.0, TOP)
s.dot(17.0, TOP)
s.cap_v(17.0, TOP, G, '', side='r')
s.txt(17.0, 12.3, 'C2 17.4n', 10.5)

s.cap_h(TOP, 17.0, 19.8, '', above=False)
s.txt(18.4, 10.2, 'C1 7nF', 10.5)
s.dot(19.8, TOP)

s.ind_v(19.8, TOP, 7.4, '', n=3)
s.ind_v(19.8, 7.4, G, '', n=3)
s.txt(19.8, 12.3, 'L 50nH', 10.5)
s.dot(20.3, 7.4)
s.txt(20.5, 8.1, 'p2=0.55', 10, ha='left')
s.w(20.3, 7.4, 23.0, 7.4)
s.res_v(23.0, 7.4, G, '', side='r')
s.txt(23.0, 8.5, 'RL 80', 11)

foot(s, ['n = C1/(C1+C2) = 0.287（晶体管侧），p2 = 0.55（负载侧）；C_b、C_c(10uF) 短路，C_e(47uF) 短路 → 发射极交流接地；+V_CC 交流接地 → R_c 到地',
         'C1 与 C2 串联后整体并联在 L 上：C_total = C1*C2/(C1+C2) = 4.99 nF  →  f0 = 10.07 MHz'])
s.save(OUT + 'A_2025A第三题_交流等效电路.png')

# ==================== B. 共射 Y 参数等效模型 ====================
s = Sch((0, 25), (-0.6, 15), figsize=(12.0, 5.2), title='共射小信号 Y 参数等效电路（单调谐回路负载）')
G, TOP = 2.4, 9.4
s.w(0.8, G, 23.8, G, 2.2)
s.gnd(12.4, G)
s.w(1.2, TOP, 3.4, TOP)
s.w(1.2, 4.8, 3.4, 4.8)
s.w(1.2, 4.8, 1.2, TOP)
s.txt(2.3, 7.4, 'U_i', 13)
s.txt(2.65, 8.4, '+', 12)
s.txt(2.65, 5.4, '-', 12)
s.dot(3.4, TOP); s.dot(3.4, 4.8)
s.res_v(3.4, TOP, G, '', side='l')
s.txt(3.4, 10.7, 'g_ie', 11)
s.w(3.4, 4.8, 3.4, G)
s.w(6.0, TOP, 6.0, G)
s.cap_v(6.0, TOP, G, '', side='r')
s.txt(6.0, 10.7, 'C_ie', 11)
s.w(3.4, TOP, 7.8, TOP)
s.dot(6.0, TOP); s.dot(7.8, TOP)
s.csource_v(7.8, TOP, G, '', side='l')
s.txt(7.8, 10.9, 'y_fe*U_i', 11)
s.w(7.8, TOP, 11.2, TOP)
s.dot(11.2, TOP)
s.res_v(11.2, TOP, G, '', side='l')
s.txt(11.2, 10.7, 'g_oe', 11)
s.w(11.2, TOP, 13.8, TOP)
s.dot(13.8, TOP)
s.cap_v(13.8, TOP, G, '', side='r')
s.txt(13.8, 10.7, 'C_oe', 11)
s.w(13.8, TOP, 16.8, TOP)
s.dot(16.8, TOP)
s.cap_v(16.8, TOP, G, '', side='l')
s.txt(16.8, 10.7, 'C', 11)
s.w(16.8, TOP, 19.6, TOP)
s.dot(19.6, TOP)
s.ind_v(19.6, TOP, G, '', side='l', n=4)
s.txt(19.6, 10.7, 'L', 11)
s.w(19.6, TOP, 22.4, TOP)
s.dot(22.4, TOP)
s.res_v(22.4, TOP, G, '', side='r')
s.txt(22.4, 10.7, "R_L'", 11)
s.txt(21.6, 1.3, "R_L' = R_L/n^2", 10, ha='center')

foot(s, ['输入导纳 g_ie、C_ie；受控电流源 y_fe*U_i；输出导纳 g_oe、C_oe',
         "谐振回路 C // L 与折算负载 R_L' 并联，回路 Q 由三者共同决定"])
s.save(OUT + 'B_共射Y参数等效模型.png')


# ==================== C/D/E. 三点式 ====================
def san_dian(title, note_lines, extra, fname, top_extra=0):
    s = Sch((0, 20), (-0.6, 15.0 + top_extra), figsize=(9.8, 5.8), title=title)
    G = 1.8
    s.w(0.8, G, 13.0, G, 2.2)
    s.gnd(7.4, G)
    b, c, e = s.bjt(6.8, 7.4)
    s.txt(6.8, 8.7, 'VT', 11)
    s.path([(e[0], e[1]), (7.7, 6.85), (7.7, G)])
    s.dot(7.7, G)
    s.txt(7.35, 5.2, 'e', 12, ha='right')
    s.w(7.7, 7.95, 9.4, 7.95)
    s.w(9.4, 7.95, 9.4, 9.4)
    s.dot(9.4, 9.4)
    s.txt(9.8, 9.4, 'c', 12, ha='left')
    s.w(4.4, 7.4, b[0], 7.4)
    s.dot(4.4, 7.4)
    s.txt(4.0, 8.0, 'b', 12, ha='right')
    s.cap_v(4.4, 7.4, G, '', side='l')
    s.txt(3.5, 4.6, 'C2', 12, ha='right')
    s.cap_v(9.4, 9.4, G, '', side='r')
    s.txt(10.0, 5.6, 'C1', 12, ha='left')
    s.w(4.4, 7.4, 4.4, 12.4)
    s.w(9.4, 9.4, 9.4, 12.4)
    s.dot(4.4, 12.4); s.dot(9.4, 12.4)
    if extra == 'clapp':
        s.w(4.4, 12.4, 5.4, 12.4)
        s.ind_h(12.4, 5.4, 7.0, '', above=True, n=2)
        s.txt(6.2, 13.15, 'L', 12)
        s.cap_h(12.4, 7.0, 8.4, '', above=True)
        s.txt(7.7, 13.15, 'C3', 12)
        s.w(8.4, 12.4, 9.4, 12.4)
        s.txt(6.9, 14.1, 'C3 << C1, C2   =>   C_total ~ C3', 11)
        s.txt(6.9, 14.75, 'f0 ~ 1/(2*pi*sqrt(L*C3))', 11)
    elif extra == 'seiler':
        s.w(4.4, 12.4, 5.2, 12.4)
        s.ind_h(12.4, 5.2, 6.7, '', above=True, n=2)
        s.txt(5.95, 13.15, 'L', 12)
        s.cap_h(12.4, 6.7, 8.4, '', above=True)
        s.txt(7.55, 13.15, 'C3', 12)
        s.w(8.4, 12.4, 9.4, 12.4)
        s.w(4.4, 12.4, 4.4, 14.2)
        s.w(9.4, 12.4, 9.4, 14.2)
        s.cap_h(14.2, 5.4, 8.2, '', above=True)
        s.txt(6.8, 14.9, 'C4', 12)
        s.w(4.4, 14.2, 5.4, 14.2)
        s.w(8.2, 14.2, 9.4, 14.2)
        s.txt(6.9, 15.9, 'C_total ~ C3 + C4,   f0 ~ 1/(2*pi*sqrt(L*(C3+C4)))', 10.5)
    else:
        s.w(4.4, 12.4, 5.4, 12.4)
        s.ind_h(12.4, 5.4, 8.4, '', above=True, n=3)
        s.txt(6.9, 13.15, 'L', 12)
        s.w(8.4, 12.4, 9.4, 12.4)
        s.txt(6.9, 14.1, 'f0 = 1/(2*pi*sqrt(L*C1*C2/(C1+C2)))', 11)
        s.txt(6.9, 14.75, '反馈系数 F = C1 / C2', 11)
    foot(s, note_lines)
    s.save(OUT + fname)


san_dian('电容三点式（考毕兹）交流等效电路',
         ['交流通路：发射极接地（b-e 间 C2、c-e 间 C1、c-b 间 L）',
          '射同基反：与 e 相连的 C1、C2 同为容性（符合）'],
         None, 'C_考毕兹.png')
san_dian('克拉泼（Clapp）振荡器 交流等效电路',
         ['在电感支路串入 C3：C3 远小于 C1、C2 时回路总电容约为 C3',
          '削弱管子结电容对频率稳定度的影响，频稳度高于考毕兹'],
         'clapp', 'D_克拉泼.png')
san_dian('西勒（Seiler）振荡器 交流等效电路',
         ['在 L+C3 支路上再并入 C4：回路总电容约为 C3+C4',
          '用 C4 调频、C3 定频，是克拉泼的改进（调频范围更宽）'],
         'seiler', 'E_西勒.png', top_extra=1.4)
print('ALL DONE')
