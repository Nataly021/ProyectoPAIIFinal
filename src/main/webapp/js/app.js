function filtrarTabla(idBuscador, idTabla) {
    const texto = document.getElementById(idBuscador).value.toLowerCase();
    const filas = document.querySelectorAll("#" + idTabla + " tbody tr");

    filas.forEach(function (fila) {
        if (fila.classList.contains("fila-vacia")) {
            return;
        }

        fila.style.display =
            fila.innerText.toLowerCase().includes(texto) ? "" : "none";
    });
}

function confirmar(mensaje) {
    return window.confirm(mensaje);
}

function completarPropietario(select) {
    const nombre = document.getElementById("propietario");
    const telefono = document.getElementById("telefono");

    if (select.value === "") {
        nombre.readOnly = false;
        telefono.readOnly = false;
        return;
    }

    const opcion = select.options[select.selectedIndex];

    nombre.value = opcion.getAttribute("data-nombre");
    telefono.value = opcion.getAttribute("data-telefono");
    nombre.readOnly = true;
    telefono.readOnly = true;
}
