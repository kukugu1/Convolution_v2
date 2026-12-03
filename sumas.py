"""Calculadora de sumas y productos por posición.

Pega tus listas separadas por comas, tal como las escribes en el chat.
"""


def leer_lista(texto):
    """Convierte '0,3175,3024' en [0, 3175, 3024]. Acepta espacios y negativos."""
    numeros = []
    for parte in texto.replace(";", ",").split(","):
        parte = parte.strip()
        if parte:
            valor = float(parte)
            numeros.append(int(valor) if valor.is_integer() else valor)
    return numeros


def formato(n):
    """Muestra el número con comas de miles (40675 -> 40,675)."""
    if isinstance(n, float):
        return f"{n:,.4f}".rstrip("0").rstrip(".")
    return f"{n:,}"


def mostrar_int32(total):
    """Muestra el total como entero de 32 bits con signo (complemento a dos)."""
    if isinstance(total, float):
        if not total.is_integer():
            print("32 bits con signo: no aplica (el resultado no es un entero)")
            return
        total = int(total)

    minimo, maximo = -(2**31), 2**31 - 1
    envuelto = ((total + 2**31) % 2**32) - 2**31
    bits = format(total & 0xFFFFFFFF, "032b")
    binario = " ".join(bits[i:i + 8] for i in range(0, 32, 8))

    print("32 bits con signo (int32):")
    print(f"  Valor:       {envuelto:,}")
    print(f"  Hexadecimal: 0x{total & 0xFFFFFFFF:08X}")
    print(f"  Binario:     {binario}")
    if not minimo <= total <= maximo:
        print(f"  AVISO: desbordamiento, {formato(total)} no cabe en 32 bits con signo "
              f"(rango {minimo:,} a {maximo:,}).")


def pedir_lista(mensaje):
    """Pide una lista hasta que sea válida."""
    while True:
        texto = input(mensaje)
        try:
            lista = leer_lista(texto)
            if lista:
                return lista
            print("La lista está vacía, intenta de nuevo.")
        except ValueError:
            print("Hay algo que no es un número. Revisa la lista e intenta de nuevo.")


def opcion_sumar():
    datos = pedir_lista("Pega la lista: ")
    total = sum(datos)
    print(f"\nTotal (decimal): {formato(total)}   ({len(datos)} valores)")
    mostrar_int32(total)


def opcion_multiplicar():
    a = pedir_lista("Primera lista: ")
    b = pedir_lista("Segunda lista:  ")
    if len(a) != len(b):
        print(f"\nLas listas tienen distinto tamaño ({len(a)} y {len(b)}). Revisa los datos.")
        return
    productos = [x * y for x, y in zip(a, b)]
    print("\nProductos:", ", ".join(str(p) for p in productos))
    total = sum(productos)
    print(f"Total (decimal): {formato(total)}   ({len(productos)} valores)")
    mostrar_int32(total)


def main():
    while True:
        print("\n--- Menú ---")
        print("1) Sumar una lista")
        print("2) Multiplicar dos listas por posición y sumar")
        print("0) Salir")
        opcion = input("Elige una opción: ").strip()

        if opcion == "1":
            opcion_sumar()
        elif opcion == "2":
            opcion_multiplicar()
        elif opcion == "0":
            print("¡Hasta luego!")
            break
        else:
            print("Opción no válida.")


if __name__ == "__main__":
    main()