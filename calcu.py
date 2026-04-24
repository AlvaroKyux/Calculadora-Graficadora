import tkinter as tk

historial = []

def graficar():
    if not historial:
        print("Sin operaciones para graficar\n")
        return

    rango_x = [i * 0.25 for i in range(-80, 81)]

    ventana = tk.Tk()
    ventana.title("Gráfica de funciones")
    ventana.configure(bg="#0d0d0f")

    canvas = tk.Canvas(ventana, width=800, height=500, bg="#0d0d0f", highlightthickness=0)
    canvas.pack(padx=20, pady=20)

    W, H = 800, 500
    margen = 50

    x_min, x_max = -20, 20
    y_min, y_max = -20, 20

    def a_px(xval, yval):
        cx = margen + (xval - x_min) / (x_max - x_min) * (W - 2 * margen)
        cy = H - margen - (yval - y_min) / (y_max - y_min) * (H - 2 * margen)
        return cx, cy

    # Fondo cuadrícula
    for i in range(-20, 21, 5):
        x1, y1 = a_px(i, y_min)
        x2, y2 = a_px(i, y_max)
        canvas.create_line(x1, y1, x2, y2, fill="#1a1a22", width=1)

        x1, y1 = a_px(x_min, i)
        x2, y2 = a_px(x_max, i)
        canvas.create_line(x1, y1, x2, y2, fill="#1a1a22", width=1)

    # Ejes
    ox1, oy1 = a_px(x_min, 0)
    ox2, oy2 = a_px(x_max, 0)
    canvas.create_line(ox1, oy1, ox2, oy2, fill="#555560", width=1)

    oy1x, oy1y = a_px(0, y_min)
    oy2x, oy2y = a_px(0, y_max)
    canvas.create_line(oy1x, oy1y, oy2x, oy2y, fill="#555560", width=1)

    # Marcas en ejes
    for i in range(-20, 21, 5):
        if i == 0:
            continue
        px, py = a_px(i, 0)
        canvas.create_line(px, py - 4, px, py + 4, fill="#555560", width=1)
        canvas.create_text(px, py + 12, text=str(i), fill="#555560", font=("Courier", 8))

        px, py = a_px(0, i)
        canvas.create_line(px - 4, py, px + 4, py, fill="#555560", width=1)
        canvas.create_text(px - 18, py, text=str(i), fill="#555560", font=("Courier", 8))

    # Etiquetas ejes
    px, py = a_px(x_max, 0)
    canvas.create_text(px + 10, py, text="x", fill="#888888", font=("Courier", 10, "bold"))
    px, py = a_px(0, y_max)
    canvas.create_text(px, py - 12, text="y", fill="#888888", font=("Courier", 10, "bold"))

    colores = ["#c8f135", "#6ef0d4", "#ff5566", "#ffaa33", "#aa88ff"]

    for idx, expr in enumerate(historial):
        color = colores[idx % len(colores)]
        puntos = []

        for xval in rango_x:
            try:
                expr_func = ""
                i = 0
                while i < len(expr):
                    if expr[i].isdigit() and i + 1 < len(expr) and expr[i + 1] == 'x':
                        expr_func += expr[i] + '*'
                    else:
                        expr_func += expr[i]
                    i += 1
                yval = eval(expr_func, {"x": xval, "__builtins__": {}})
                if isinstance(yval, (int, float)) and y_min <= yval <= y_max:
                    px, py = a_px(xval, yval)
                    puntos.append((px, py))
                else:
                    if len(puntos) > 1:
                        canvas.create_line(puntos, fill=color, width=2, smooth=True)
                    puntos = []
            except:
                if len(puntos) > 1:
                    canvas.create_line(puntos, fill=color, width=2, smooth=True)
                puntos = []

        if len(puntos) > 1:
            canvas.create_line(puntos, fill=color, width=2, smooth=True)

        # Leyenda
        ly = 20 + idx * 22
        canvas.create_line(W - 180, ly, W - 155, ly, fill=color, width=2)
        canvas.create_text(W - 148, ly, text=f"f(x) = {expr}", fill=color,
                           font=("Courier", 9), anchor="w")

    ventana.mainloop()

def evaluar_seguro(expresion):
    permitidos = set("0123456789+-*/.()% \txe")
    if not all(c in permitidos for c in expresion.replace("**", "")):
        return None
    try:
        resultado = eval(expresion, {"x": 0, "__builtins__": {}})
        if isinstance(resultado, (int, float)):
            return resultado
        return None
    except:
        return None

print("Calculadora | usa 'x' para definir funciones, ej: x**2 + 3*x - 5")
print("Comandos: 'historial', 'grafica', 'salir'\n")

while True:
    expresion = input("Ingresa una operación: ").strip()

    if expresion == "salir":
        break
    elif expresion == "historial":
        print("\n".join(historial) if historial else "Sin operaciones aún")
        print()
    elif expresion == "grafica":
        graficar()
    else:
        resultado = evaluar_seguro(expresion)
        if resultado is None:
            print("Expresión inválida\n")
        else:
            print(f"f(0) = {resultado}\n")
            historial.append(expresion)