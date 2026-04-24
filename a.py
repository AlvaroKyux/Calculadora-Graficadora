import re

# ─────────────────────────────────────────
#  DEFINICIÓN DE TOKENS
# ─────────────────────────────────────────
TOKEN_PATTERNS = [
    ('NUMERO',     r'\d+(\.\d+)?'),     # enteros y decimales positivos
    ('POTENCIA',   r'\^'),              # operador potencia
    ('MULT',       r'\*'),              # operador multiplicación
    ('DIV',        r'\/'),              # operador división
    ('SUMA',       r'\+'),              # operador suma
    ('RESTA',      r'\-'),              # operador resta / signo negativo
    ('PAR_IZQ',    r'\('),              # paréntesis izquierdo
    ('PAR_DER',    r'\)'),              # paréntesis derecho
    ('ESPACIO',    r'\s+'),             # espacios (se ignoran)
]

MASTER_PATTERN = '|'.join(f'(?P<{name}>{pattern})' for name, pattern in TOKEN_PATTERNS)


# ─────────────────────────────────────────
#  ANALIZADOR LÉXICO
# ─────────────────────────────────────────
def tokenizar(expresion):
    tokens = []
    for match in re.finditer(MASTER_PATTERN, expresion):
        tipo = match.lastgroup
        valor = match.group()
        if tipo == 'ESPACIO':
            continue
        tokens.append((tipo, valor))
    return tokens


# ─────────────────────────────────────────
#  PARSER / EVALUADOR (descenso recursivo)
# ─────────────────────────────────────────
class Parser:
    def __init__(self, tokens):
        self.tokens = tokens
        self.pos = 0

    def token_actual(self):
        if self.pos < len(self.tokens):
            return self.tokens[self.pos]
        return None

    def consumir(self, tipo_esperado):
        tok = self.token_actual()
        if tok and tok[0] == tipo_esperado:
            self.pos += 1
            return tok
        raise SyntaxError(f"Se esperaba {tipo_esperado}, se encontró {tok}")

    # expr → term (('+' | '-') term)*
    def expr(self):
        resultado = self.term()
        while self.token_actual() and self.token_actual()[0] in ('SUMA', 'RESTA'):
            op = self.token_actual()[0]
            self.pos += 1
            derecha = self.term()
            if op == 'SUMA':
                resultado += derecha
            else:
                resultado -= derecha
        return resultado

    # term → potencia (('*' | '/') potencia)*
    def term(self):
        resultado = self.potencia()
        while self.token_actual() and self.token_actual()[0] in ('MULT', 'DIV'):
            op = self.token_actual()[0]
            self.pos += 1
            derecha = self.potencia()
            if op == 'MULT':
                resultado *= derecha
            else:
                if derecha == 0:
                    raise ZeroDivisionError("División entre cero no está permitida.")
                resultado /= derecha
        return resultado

    # potencia → factor ('^' factor)*   (asociatividad derecha)
    def potencia(self):
        base = self.factor()
        if self.token_actual() and self.token_actual()[0] == 'POTENCIA':
            self.pos += 1
            exponente = self.potencia()   # recursión para asociatividad derecha
            return base ** exponente
        return base

    # factor → NUMERO | '(' expr ')' | '-' factor
    def factor(self):
        tok = self.token_actual()
        if tok is None:
            raise SyntaxError("Expresión incompleta.")
        if tok[0] == 'NUMERO':
            self.pos += 1
            return float(tok[1])
        if tok[0] == 'PAR_IZQ':
            self.pos += 1
            valor = self.expr()
            self.consumir('PAR_DER')
            return valor
        if tok[0] == 'RESTA':
            self.pos += 1
            return -self.factor()
        raise SyntaxError(f"Token inesperado: {tok}")


def evaluar(expresion):
    tokens = tokenizar(expresion)
    parser = Parser(tokens)
    resultado = parser.expr()
    if parser.token_actual() is not None:
        raise SyntaxError("Expresión inválida: tokens sobrantes.")
    return resultado


# ─────────────────────────────────────────
#  INTERFAZ DE USUARIO
# ─────────────────────────────────────────
def mostrar_tokens(expresion):
    tokens = tokenizar(expresion)
    print("\n┌─────────────────────────────────────────────────────┐")
    print("│              ANÁLISIS LÉXICO – TOKENS               │")
    print("├──────────────┬──────────────┬────────────────────────┤")
    print("│   Token #    │    Tipo      │        Valor           │")
    print("├──────────────┼──────────────┼────────────────────────┤")
    for i, (tipo, valor) in enumerate(tokens, 1):
        print(f"│  {str(i):<11} │ {tipo:<12} │ {valor:<22} │")
    print("└──────────────┴──────────────┴────────────────────────┘")
    return tokens


def mostrar_clasificacion():
    print("\n┌────────────────────────────────────────────────────────────────┐")
    print("│              CLASIFICACIÓN DE TOKENS                          │")
    print("├────────────────┬───────────────────┬───────────────────────────┤")
    print("│    Token       │  Clasificación    │  Descripción              │")
    print("├────────────────┼───────────────────┼───────────────────────────┤")
    clasificaciones = [
        ("NUMERO",   "Literal numérico",  "Entero o decimal (+ o -)"),
        ("SUMA",     "Operador aritmét.", "Operación de adición"),
        ("RESTA",    "Operador aritmét.", "Operación de sustracción"),
        ("MULT",     "Operador aritmét.", "Operación de multiplicación"),
        ("DIV",      "Operador aritmét.", "Operación de división"),
        ("POTENCIA", "Operador aritmét.", "Operación de potenciación"),
        ("PAR_IZQ",  "Símbolo/Delimit.",  "Apertura de agrupación"),
        ("PAR_DER",  "Símbolo/Delimit.",  "Cierre de agrupación"),
    ]
    for tok, clas, desc in clasificaciones:
        print(f"│ {tok:<14} │ {clas:<17} │ {desc:<25} │")
    print("└────────────────┴───────────────────┴───────────────────────────┘")


def main():
    print("╔══════════════════════════════════════════════════════╗")
    print("║  CALCULADORA CON ANALIZADOR LÉXICO                  ║")
    print("║  Operaciones: + - * / ^ () y números negativos      ║")
    print("╚══════════════════════════════════════════════════════╝")
    print("Escribe 'salir' para terminar | 'tokens' para ver clasificación\n")

    while True:
        try:
            entrada = input(">> Ingresa una expresión: ").strip()
            if entrada.lower() == 'salir':
                print("¡Hasta luego!")
                break
            if entrada.lower() == 'tokens':
                mostrar_clasificacion()
                continue
            if not entrada:
                continue

            tokens = mostrar_tokens(entrada)
            resultado = evaluar(entrada)

            # Mostrar entero si no hay parte decimal
            if resultado == int(resultado):
                resultado = int(resultado)

            print(f"\n  ✔  Resultado: {entrada} = {resultado}\n")

        except ZeroDivisionError as e:
            print(f"\n  ✖  Error: {e}\n")
        except SyntaxError as e:
            print(f"\n  ✖  Error de sintaxis: {e}\n")
        except Exception as e:
            print(f"\n  ✖  Error inesperado: {e}\n")


if __name__ == "__main__":
    main()
