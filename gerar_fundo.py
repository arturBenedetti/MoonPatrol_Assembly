import sys
from PIL import Image

VGA = {0:(0,0,0),1:(0,0,170),2:(0,170,0),3:(0,170,170),4:(170,0,0),5:(170,0,170),
       6:(170,85,0),8:(85,85,85),9:(85,85,255),10:(85,255,85),11:(85,255,255),
       12:(255,85,85),13:(255,85,255),14:(255,255,85),15:(255,255,255)}

def cor(rgb):
    r, g, b = rgb
    if (r, g, b) == (128, 128, 128):
        return 7                      # ceu = transparente
    # cores das imagens: ciano, azul, verde claro, verde escuro
    tabela = {
        (0, 151, 174): 3,             # ciano (relevo azul)
        (0, 0, 255): 9,               # azul forte (sombras)
    }
    if (r, g, b) in tabela:
        return tabela[(r, g, b)]
    return min(VGA, key=lambda k: sum((a - c) ** 2 for a, c in zip(VGA[k], rgb)))

def main():
    png, saida, rotulo = sys.argv[1:4]
    cell = int(sys.argv[sys.argv.index("--cell")+1]) if "--cell" in sys.argv else 1
    opaco = "--opaco" in sys.argv     # azul: ceu (cor 7) vira preto (0)
    im = Image.open(png).convert("RGBA")
    bg = Image.new("RGBA", im.size, (136, 136, 136, 255))   # transparente vira cinza
    bg.alpha_composite(im)
    im = bg.convert("RGB")
    cols, rows = im.width // cell, im.height // cell
    uso = {}
    linhas = []
    for r in range(rows):
        vals = []
        for c in range(cols):
            v = cor(im.getpixel((c*cell + cell//2, r*cell + cell//2)))
            if opaco and v == 7:
                v = 0
            uso[v] = uso.get(v, 0) + 1
            vals.append(v)
        linhas.append(vals)
    with open(saida, "w") as f:
        f.write("; gerado por gerar_fundo.py: %dx%d\n" % (cols, rows))
        for i, vals in enumerate(linhas):
            for j in range(0, cols, 16):
                pref = rotulo + " " if (i == 0 and j == 0) else "          "
                f.write(pref + "DB " + ", ".join(str(x) for x in vals[j:j+16]) + "\n")
    print("tamanho: %dx%d (BG_W x BG_H)" % (cols, rows))
    print("cores usadas (indice: pixels):", uso)

main()