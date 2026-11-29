<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="java.time.*"%>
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

    String paginaActiva = "vacunacion";
    String tituloPagina = "VACUNACIÓN";
    String subtituloPagina = "Control de vacunas y próximas dosis";

    boolean puedeRegistrar =
            Acceso.tieneRol(request, Acceso.ADMIN, Acceso.VETERINARIO);

    String[] campos = {"idMascota", "idVeterinario", "vacuna", "lote",
        "fechaAplicacion", "proximaDosis", "observaciones"};

    boolean reenviado = request.getAttribute("error") != null;

    String filtroTexto = Util.limpiar(request.getParameter("mascota"));
    int filtroMascota = filtroTexto.matches("\\d{1,9}")
            ? Integer.parseInt(filtroTexto) : 0;

    LocalDate hoy = LocalDate.now();

    Map<String, String> d = new HashMap<>();
    List<String[]> mascotas = new ArrayList<>();
    List<String[]> veterinarios = new ArrayList<>();
    List<String[]> registros = new ArrayList<>();
    boolean cargaFallida = false;

    if (reenviado) {
        for (String c : campos) {
            d.put(c, Util.limpiar(request.getParameter(c)));
        }
    } else {
        d.put("fechaAplicacion", hoy.toString());

        if (filtroMascota > 0) {
            d.put("idMascota", String.valueOf(filtroMascota));
        }
    }

    String sqlLista =
            "SELECT m.IdMascota, m.Nombre, x.Vacuna, x.Lote, "
            + "x.FechaAplicacion, x.ProximaDosis, v.NombreCompleto, "
            + "CASE WHEN EXISTS (SELECT 1 FROM Vacunaciones y "
            + "WHERE y.IdMascota = x.IdMascota AND y.Vacuna = x.Vacuna "
            + "AND y.FechaAplicacion > x.FechaAplicacion) "
            + "THEN 1 ELSE 0 END AS Renovada "
            + "FROM Vacunaciones x "
            + "INNER JOIN Mascotas m ON m.IdMascota = x.IdMascota "
            + "INNER JOIN Veterinarios v ON v.IdVeterinario = x.IdVeterinario "
            + (filtroMascota > 0 ? "WHERE x.IdMascota = ? " : "")
            + "ORDER BY x.FechaAplicacion DESC, x.IdVacunacion DESC";

    try (Connection cn = ConexionDB.getConexion()) {

        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT IdMascota, Nombre, NombrePropietario "
                + "FROM Mascotas WHERE Estado = 1 ORDER BY Nombre");
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                mascotas.add(new String[] {
                    String.valueOf(rs.getInt("IdMascota")),
                    rs.getString("Nombre") + " ("
                            + rs.getString("NombrePropietario") + ")"
                });
            }
        }

        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT IdVeterinario, NombreCompleto "
                + "FROM Veterinarios WHERE Estado = 1 "
                + "ORDER BY NombreCompleto");
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                veterinarios.add(new String[] {
                    String.valueOf(rs.getInt("IdVeterinario")),
                    rs.getString("NombreCompleto")
                });
            }
        }

        try (PreparedStatement ps = cn.prepareStatement(sqlLista)) {

            if (filtroMascota > 0) {
                ps.setInt(1, filtroMascota);
            }

            try (ResultSet rs = ps.executeQuery()) {

                while (rs.next()) {
                    java.sql.Date proxima = rs.getDate("ProximaDosis");
                    String estado;

                    if (proxima == null) {
                        estado = "Sin próxima dosis";
                    } else if (rs.getInt("Renovada") == 1) {
                        estado = "Renovada";
                    } else if (proxima.toLocalDate().isBefore(hoy)) {
                        estado = "Vencida";
                    } else if (!proxima.toLocalDate().isAfter(
                            hoy.plusDays(30))) {
                        estado = "Próxima";
                    } else {
                        estado = "Al día";
                    }

                    registros.add(new String[] {
                        String.valueOf(rs.getInt("IdMascota")),
                        rs.getString("Nombre"),
                        rs.getString("Vacuna"),
                        rs.getString("Lote"),
                        Util.fecha(rs.getDate("FechaAplicacion")),
                        Util.fecha(proxima),
                        rs.getString("NombreCompleto"),
                        estado
                    });
                }
            }
        }

    } catch (SQLException e) {
        cargaFallida = true;
        application.log("Error al cargar las vacunas", e);
    }

    String mascotaActual = d.get("idMascota");
    String vetActual = d.get("idVeterinario");
%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>PawCare | Vacunación</title>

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
                No se pudieron cargar las vacunas.
            </div>
        <% } %>

        <% if (puedeRegistrar) { %>
        <section class="panel-formulario">

            <h2>Registrar vacuna</h2>
            <p class="nota">Los campos con asterisco (*) son obligatorios.</p>

            <form action="${pageContext.request.contextPath}/VacunacionServlet"
                  method="POST">

                <div class="form-grid">

                    <div class="campo-form">
                        <label for="idMascota">Mascota *</label>
                        <select id="idMascota" name="idMascota" required>
                            <option value="">Selecciona</option>
                            <% for (String[] m : mascotas) { %>
                                <option value="<%= m[0] %>"<%= sel(mascotaActual, m[0]) %>>
                                    <%= Util.esc(m[1]) %>
                                </option>
                            <% } %>
                        </select>
                    </div>

                    <div class="campo-form">
                        <label for="idVeterinario">Veterinario *</label>
                        <select id="idVeterinario" name="idVeterinario" required>
                            <option value="">Selecciona</option>
                            <% for (String[] v : veterinarios) { %>
                                <option value="<%= v[0] %>"<%= sel(vetActual, v[0]) %>>
                                    <%= Util.esc(v[1]) %>
                                </option>
                            <% } %>
                        </select>
                    </div>

                    <div class="campo-form">
                        <label for="vacuna">Vacuna *</label>
                        <input type="text" id="vacuna" name="vacuna"
                               maxlength="100" required
                               value="<%= Util.esc(d.get("vacuna")) %>">
                    </div>

                    <div class="campo-form">
                        <label for="lote">Lote</label>
                        <input type="text" id="lote" name="lote"
                               maxlength="50"
                               value="<%= Util.esc(d.get("lote")) %>">
                    </div>

                    <div class="campo-form">
                        <label for="fechaAplicacion">Fecha de aplicación *</label>
                        <input type="date" id="fechaAplicacion"
                               name="fechaAplicacion" required
                               max="<%= hoy %>"
                               value="<%= Util.esc(d.get("fechaAplicacion")) %>">
                    </div>

                    <div class="campo-form">
                        <label for="proximaDosis">Próxima dosis</label>
                        <input type="date" id="proximaDosis"
                               name="proximaDosis"
                               value="<%= Util.esc(d.get("proximaDosis")) %>">
                    </div>

                    <div class="campo-form ancho-completo">
                        <label for="observaciones">Observaciones</label>
                        <textarea id="observaciones" name="observaciones"
                                  maxlength="300"><%= Util.esc(d.get("observaciones")) %></textarea>
                    </div>

                </div>

                <div class="form-botones">
                    <button type="submit" class="btn-guardar">
                        <i class="fa-solid fa-syringe"></i>
                        Guardar vacuna
                    </button>
                </div>

            </form>
        </section>
        <% } %>

        <section class="tabla-contenedor">

            <div class="tabla-encabezado">
                <div>
                    <h2>Vacunas aplicadas</h2>
                    <p><%= filtroMascota > 0
                            ? "Mostrando una sola mascota"
                            : "Todas las vacunas registradas" %></p>
                </div>

                <div class="buscador">
                    <i class="fa-solid fa-magnifying-glass"></i>
                    <input type="text" id="buscarVacuna"
                           placeholder="Buscar vacuna..."
                           onkeyup="filtrarTabla('buscarVacuna', 'tablaVacunas')">
                </div>
            </div>

            <% if (filtroMascota > 0) { %>
            <div class="filtros">
                <a href="${pageContext.request.contextPath}/vacunacion.jsp">Ver todas las mascotas</a>
            </div>
            <% } %>

            <div class="tabla-responsive">
                <table class="tabla-datos" id="tablaVacunas">
                    <thead>
                        <tr>
                            <th>Mascota</th>
                            <th>Vacuna</th>
                            <th>Lote</th>
                            <th>Aplicada</th>
                            <th>Próxima dosis</th>
                            <th>Veterinario</th>
                            <th>Estado</th>
                        </tr>
                    </thead>
                    <tbody>
                    <% if (registros.isEmpty()) { %>
                        <tr class="fila-vacia">
                            <td colspan="7" class="sin-registros">
                                <i class="fa-solid fa-syringe"></i>
                                No hay vacunas registradas.
                            </td>
                        </tr>
                    <% } %>
                    <% for (String[] r : registros) {
                           String clase = r[7].equals("Vencida") ? "vencida"
                                   : r[7].equals("Próxima") ? "proxima"
                                   : r[7].equals("Al día") ? "atendida"
                                   : "activo"; %>
                        <tr>
                            <td>
                                <a href="${pageContext.request.contextPath}/mascota_detalle.jsp?id=<%= r[0] %>">
                                    <%= Util.esc(r[1]) %>
                                </a>
                            </td>
                            <td><strong><%= Util.esc(r[2]) %></strong></td>
                            <td><%= Util.esc(Util.guion(r[3])) %></td>
                            <td><%= Util.esc(r[4]) %></td>
                            <td><%= Util.esc(r[5]) %></td>
                            <td><%= Util.esc(r[6]) %></td>
                            <td><span class="estado <%= clase %>"><%= Util.esc(r[7]) %></span></td>
                        </tr>
                    <% } %>
                    </tbody>
                </table>
            </div>

        </section>

    </main>

</div>

<script src="${pageContext.request.contextPath}/js/app.js"></script>

</body>
</html>
