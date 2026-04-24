historial = []

print("Calculadora | operaciones: + - * / y paréntesis, escribe una operación ej: 1+2")
print("Escribe 'historial' para ver operaciones o 'salir' para terminar\n")

while True:
    expresion = input("Ingresa una operación: ")

    if expresion == "salir":
        break
    elif expresion == "historial":
        print("\n".join(historial) if historial else "Sin operaciones aún")
    else:
        try:
            resultado = eval(expresion)
            print(f"= {resultado}\n")
            historial.append(f"{expresion} = {resultado}")
        except:
            print("Expresión inválida\n")