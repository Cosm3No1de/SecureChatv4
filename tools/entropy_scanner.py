#!/usr/bin/env python3
import os
import math
import re
import argparse

def calculate_shannon_entropy(data):
    """
    Calcula la entropía de Shannon para una cadena de texto.
    A mayor entropía, mayor aleatoriedad (típico de claves, tokens, hashes).
    """
    if not data:
        return 0
    entropy = 0
    for x in set(data):
        p_x = float(data.count(x)) / len(data)
        entropy += - p_x * math.log(p_x, 2)
    return entropy

def scan_file_for_secrets(filepath, threshold):
    secrets_found = []
    # Regex para buscar cadenas literales (entre comillas simples o dobles) de más de 15 caracteres
    string_regex = re.compile(r'["\']([^"\']{16,})["\']')
    
    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            for line_num, line in enumerate(f, 1):
                matches = string_regex.findall(line)
                for match in matches:
                    # Ignorar cadenas con espacios (suelen ser oraciones o textos de UI)
                    if ' ' in match:
                        continue
                    
                    entropy = calculate_shannon_entropy(match)
                    if entropy > threshold:
                        secrets_found.append({
                            'line': line_num,
                            'string': match,
                            'entropy': entropy
                        })
    except (UnicodeDecodeError, FileNotFoundError):
        pass # Ignorar archivos binarios o que no se pueden leer
    
    return secrets_found

def main():
    parser = argparse.ArgumentParser(description="Escáner de Entropía para detectar secretos hardcodeados (Claves API, Tokens).")
    parser.add_argument('-d', '--directory', default='.', help="Directorio a escanear (por defecto: actual)")
    parser.add_argument('-t', '--threshold', type=float, default=4.5, help="Umbral de entropía (por defecto: 4.5)")
    parser.add_argument('-e', '--extensions', nargs='+', default=['.dart', '.yaml', '.json', '.xml', '.properties', '.gradle', '.swift', '.m', '.h', '.kt', '.java'], help="Extensiones de archivos a escanear")
    
    args = parser.parse_args()
    
    print(f"[*] Iniciando escaneo de entropía en '{args.directory}' (Umbral: {args.threshold})...")
    
    found_issues = False
    
    # Directorios a ignorar
    ignore_dirs = ['.git', 'build', '.dart_tool', 'macos/Flutter/ephemeral', 'ios/Pods', 'android/.gradle', 'windows/flutter/ephemeral']
    
    for root, dirs, files in os.walk(args.directory):
        # Saltar directorios ignorados
        if any(skip in root for skip in ignore_dirs):
            continue
            
        for file in files:
            if any(file.endswith(ext) for ext in args.extensions):
                filepath = os.path.join(root, file)
                secrets = scan_file_for_secrets(filepath, args.threshold)
                
                if secrets:
                    found_issues = True
                    print(f"\n[!] Posibles secretos detectados en: {filepath}")
                    for secret in secrets:
                        # Enmascarar parte del secreto para no mostrarlo completo en los logs
                        masked_secret = f"{secret['string'][:5]}...{secret['string'][-4:]}" if len(secret['string']) > 10 else secret['string']
                        print(f"    Línea {secret['line']}: Entropía: {secret['entropy']:.2f} -> {masked_secret}")

    if not found_issues:
        print("\n[+] ¡Escaneo completado! No se encontraron cadenas de alta entropía (Tu app está limpia).")
    else:
        print("\n[-] Escaneo completado. Por favor revisa los hallazgos.")
        print("    Nota: Algunos pueden ser falsos positivos (como hashes SHA-256 o identificadores).")

if __name__ == '__main__':
    main()
