<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="java.util.*"%>
<%@page import="com.mycompany.pawcarepaii.ConexionDB"%>
<%@page import="com.mycompany.pawcarepaii.Acceso"%>
<%@page import="com.mycompany.pawcarepaii.Util"%>
<%!
    private String sel(String actual, String opcion) {
        return opcion.equals(actual) ? " selected" : "";
    }
%>
<%
    if (!Acceso.exigirSesion(request, response)) {
        return;
    }

    String paginaActiva = "mascotas";
    String tituloPagina = "MASCOTAS";
    String subtituloPagina = "Registro y gestión de pacientes";

    boolean puedeEliminar =
            Acceso.tieneRol(request, Acceso.ADMIN, Acceso.RECEPCION);

    String[] campos = {"nombre", "especie", "raza", "sexo",
        "fechaNacimiento", "color", "peso", "propietario",
        "telefono", "observaciones", "idPropietario"};

    String accion = Util.limpiar(request.getParameter("accion"));
    boolean reenviado = accion.equals("guardar") || accion.equals("editar");

    String idEdicion = reenviado
            ? request.getParameter("id") : request.getParameter("editar");

    boolean editando = idEdicion != null && idEdicion.matches("\\d{1,9}");

    Map<String, String> d = new HashMap<>();
    List<String[]> propietarios = new ArrayList<>();
    List<String[]> mascotas = new ArrayList<>();
    boolean cargaFallida = false;

    String sqlLista =
            "SELECT IdMascota, Nombre, Especie, Raza, Sexo, "
            + "NombrePropietario, TelefonoPropietario "
            + "FROM Mascotas WHERE Estado = 1 ORDER BY IdMascota DESC";

    try (Connection cn = ConexionDB.getConexion()) {

        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT IdPropietario, NombreCompleto, Telefono "
                + "FROM Propietarios WHERE Estado = 1 "
                + "ORDER BY NombreCompleto");
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                String tel = rs.getString("Telefono");

                propietarios.add(new String[] {
                    String.valueOf(rs.getInt("IdPropietario")),
                    rs.getString("NombreCompleto"),
                    tel == null ? "" : tel
                });
            }
        }

        if (reenviado) {

            for (String c : campos) {
                d.put(c, Util.limpiar(request.getParameter(c)));
            }

        } else if (editando) {

            String sqlEditar =
                    "SELECT Nombre, Especie, Raza, Sexo, FechaNacimiento, "
                    + "Color, Peso, NombrePropietario, "
                    + "TelefonoPropietario, Observaciones, IdPropietario "
                    + "FROM Mascotas WHERE IdMascota = ? AND Estado = 1";

            try (PreparedStatement ps = cn.prepareStatement(sqlEditar)) {
                ps.setInt(1, Integer.parseInt(idEdicion));

                try (ResultSet rs = ps.executeQuery()) {

                    if (rs.next()) {
                        d.put("nombre", rs.getString("Nombre"));
                        d.put("especie", rs.getString("Especie"));
                        d.put("raza", rs.getString("Raza"));
                        d.put("sexo", rs.getString("Sexo"));

                        java.sql.Date nac = rs.getDate("FechaNacimiento");
                        d.put("fechaNacimiento",
                                nac == null ? "" : nac.toString());

                        d.put("color", rs.getString("Color"));

                        java.math.BigDecimal peso = rs.getBigDecimal("Peso");
                        d.put("peso",
                                peso == null ? "" : peso.toPlainString());

                        d.put("propietario",
                                rs.getString("NombrePropietario"));
                        d.put("telefono",
                                rs.getString("TelefonoPropietario"));
                        d.put("observaciones",
                                rs.getString("Observaciones"));

                        int idProp = rs.getInt("IdPropietario");
                        d.put("idPropietario",
                                rs.wasNull() ? "" : String.valueOf(idProp));
                    } else {
                        editando = false;
                    }
                }
            }
        }

        try (PreparedStatement ps = cn.prepareStatement(sqlLista);
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                mascotas.add(new String[] {
                    String.valueOf(rs.getInt("IdMascota")),
                    rs.getString("Nombre"),
                    rs.getString("Especie"),
                    rs.getString("Raza"),
                    rs.getString("Sexo"),
                    rs.getString("NombrePropietario"),
                    rs.getString("TelefonoPropietario")
                });
            }
        }

    } catch (SQLException e) {
        cargaFallida = true;
        application.log("Error al cargar mascotas", e);
    }

    String especieActual = d.get("especie");
    String sexoActual = d.get("sexo");
    String propActual = d.get("idPropietario");
%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>PawCare | Mascotas</title>

    <link rel="stylesheet"
          href="${pageContext.request.contextPath}/css/estilos.css">

    <link rel="stylesheet"
          href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.2/css/all.min.css">
</head>

<body>

<div class="contenedor">

    <%@ include file="/WEB-INF/jspf/menu.jspf" %>

    <main class="principal">

        <%@ include file="/WEB-INF/jspf/banner.jspf" %>
        <%@ include file="/WEB-INF/jspf/mensajes.jspf" %>

        <% if (cargaFallida) { %>
            <div class="mensaje-error">
                <i class="fa-solid fa-triangle-exclamation"></i>
                No se pudieron cargar las mascotas.
            </div>
        <% } %>

        <section class="panel-formulario">

            <h2><%= editando ? "Editar mascota" : "Registrar nueva mascota" %></h2>
            <p class="nota">Los campos con asterisco (*) son obligatorios.</p>

            <form action="${pageContext.request.contextPath}/MascotaServlet"
                  method="POST">

                <input type="hidden" name="accion"
                       value="<%= editando ? "editar" : "guardar" %>">

                <% if (editando) { %>
                    <input type="hidden" name="id"
                           value="<%= Util.esc(idEdicion) %>">
                <% } %>

                <div class="form-grid">

                    <div class="campo-form">
                        <label for="nombre">Nombre *</label>
                        <input type="text" id="nombre" name="nombre"
                               maxlength="100" required
                               value="<%= Util.esc(d.get("nombre")) %>">
                    </div>

                    <div class="campo-form">
                        <label for="especie">Especie *</label>
                        <select id="especie" name="especie" required>
                            <option value="">Selecciona</option>
                            <option<%= sel(especieActual, "Perro") %>>Perro</option>
                            <option<%= sel(especieActual, "Gato") %>>Gato</option>
                            <option<%= sel(especieActual, "Conejo") %>>Conejo</option>
                            <option<%= sel(especieActual, "Ave") %>>Ave</option>
                            <option<%= sel(especieActual, "Otro") %>>Otro</option>
                        </select>
                    </div>

                    <div class="campo-form">
                        <label for="raza">Raza</label>
                        <input type="text" id="raza" name="raza"
                               maxlength="100"
                               value="<%= Util.esc(d.get("raza")) %>">
                    </div>

                    <div class="campo-form">
                        <label for="sexo">Sexo *</label>
                        <select id="sexo" name="sexo" required>
                            <option value="">Selecciona</option>
                            <option<%= sel(sexoActual, "Macho") %>>Macho</option>
                            <option<%= sel(sexoActual, "Hembra") %>>Hembra</option>
                        </select>
                    </div>

                    <div class="campo-form">
                        <label for="fechaNacimiento">Fecha de nacimiento</label>
                        <input type="date" id="fechaNacimiento"
                               name="fechaNacimiento"
                               value="<%= Util.esc(d.get("fechaNacimiento")) %>">
                    </div>

                    <div class="campo-form">
                        <label for="color">Color</label>
                        <input type="text" id="color" name="color"
                               maxlength="50"
                               value="<%= Util.esc(d.get("color")) %>">
                    </div>

                    <div class="campo-form">
                        <label for="peso">Peso (kg)</label>
                        <input type="number" id="peso" name="peso"
                               step="0.01" min="0.01"
                               value="<%= Util.esc(d.get("peso")) %>">
                    </div>

                    <div class="campo-form">
                        <label for="idPropietario">Propietario registrado</label>
                        <select id="idPropietario" name="idPropietario"
                                onchange="completarPropietario(this)">
                            <option value="">Escribir manualmente</option>
                            <% for (String[] p : propietarios) { %>
                                <option value="<%= p[0] %>"
                                        data-nombre="<%= Util.esc(p[1]) %>"
                                        data-telefono="<%= Util.esc(p[2]) %>"<%= sel(propActual, p[0]) %>>
                                    <%= Util.esc(p[1]) %>
                                </option>
                            <% } %>
                        </select>
                    </div>

                    <div class="campo-form">
                        <label for="propietario">Nombre del propietario *</label>
                        <input type="text" id="propietario" name="propietario"
                               maxlength="100" required
                               value="<%= Util.esc(d.get("propietario")) %>">
                    </div>

                    <div class="campo-form">
                        <label for="telefono">Teléfono del propietario</label>
                        <input type="text" id="telefono" name="telefono"
                               maxlength="20"
                               value="<%= Util.esc(d.get("telefono")) %>">
                    </div>

                    <div class="campo-form ancho-completo">
                        <label for="observaciones">Observaciones</label>
                        <textarea id="observaciones" name="observaciones"
                                  maxlength="500"><%= Util.esc(d.get("observaciones")) %></textarea>
                    </div>

                </div>

                <div class="form-botones">
                    <button type="submit" class="btn-guardar">
                        <i class="fa-solid fa-floppy-disk"></i>
                        <%= editando ? "Guardar cambios" : "Guardar mascota" %>
                    </button>

                    <% if (editando) { %>
                        <a class="btn-secundario"
                           href="${pageContext.request.contextPath}/mascotas.jsp">
                            Cancelar edición
                        </a>
                    <% } %>
                </div>

            </form>
        </section>

        <section class="tabla-contenedor">

            <div class="tabla-encabezado">
                <div>
                    <h2>Mascotas registradas</h2>
                    <p>Lista de pacientes activos</p>
                </div>

                <div class="buscador">
                    <i class="fa-solid fa-magnifying-glass"></i>
                    <input type="text" id="buscarMascota"
                           placeholder="Buscar mascota..."
                           onkeyup="filtrarTabla('buscarMascota', 'tablaMascotas')">
                </div>
            </div>

            <div class="tabla-responsive">
                <table class="tabla-mascotas" id="tablaMascotas">
                    <thead>
                        <tr>
                            <th>ID</th>
                            <th>Nombre</th>
                            <th>Especie</th>
                            <th>Raza</th>
                            <th>Sexo</th>
                            <th>Propietario</th>
                            <th>Teléfono</th>
                            <th>Acciones</th>
                        </tr>
                    </thead>
                    <tbody>
                    <% if (mascotas.isEmpty()) { %>
                        <tr class="fila-vacia">
                            <td colspan="8" class="sin-registros">
                                <i class="fa-solid fa-paw"></i>
                                No hay mascotas registradas.
                            </td>
                        </tr>
                    <% } %>
                    <% for (String[] m : mascotas) { %>
                        <tr>
                            <td><%= m[0] %></td>
                            <td><strong><%= Util.esc(m[1]) %></strong></td>
                            <td><%= Util.esc(m[2]) %></td>
                            <td><%= Util.esc(Util.guion(m[3])) %></td>
                            <td><%= Util.esc(m[4]) %></td>
                            <td><%= Util.esc(m[5]) %></td>
                            <td><%= Util.esc(Util.guion(m[6])) %></td>
                            <td>
                                <div class="acciones">
                                    <a class="btn-accion ver" title="Ver ficha"
                                       href="${pageContext.request.contextPath}/mascota_detalle.jsp?id=<%= m[0] %>">
                                        <i class="fa-solid fa-eye"></i>
                                    </a>
                                    <a class="btn-accion editar" title="Editar"
                                       href="${pageContext.request.contextPath}/mascotas.jsp?editar=<%= m[0] %>">
                                        <i class="fa-solid fa-pen"></i>
                                    </a>
                                    <% if (puedeEliminar) { %>
                                    <form action="${pageContext.request.contextPath}/MascotaServlet"
                                          method="POST"
                                          onsubmit="return confirmar('¿Eliminar esta mascota?')">
                                        <input type="hidden" name="accion" value="eliminar">
                                        <input type="hidden" name="id" value="<%= m[0] %>">
                                        <button type="submit" class="btn-accion eliminar"
                                                title="Eliminar">
                                            <i class="fa-solid fa-trash"></i>
                                        </button>
                                    </form>
                                    <% } %>
                                </div>
                            </td>
                        </tr>
                    <% } %>
                    </tbody>
                </table>
            </div>

        </section>

    </main>

</div>

<script src="${pageContext.request.contextPath}/js/app.js"></script>
<script>
    (function () {
        const select = document.getElementById("idPropietario");

        if (select.value !== "") {
            completarPropietario(select);
        }
    })();
</script>

</body>
</html>
