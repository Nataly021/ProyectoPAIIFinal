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

    String paginaActiva = "historial";
    String tituloPagina = "HISTORIAL CLÍNICO";
    String subtituloPagina = "Consultas, diagnósticos y tratamientos";

    boolean puedeRegistrar =
            Acceso.tieneRol(request, Acceso.ADMIN, Acceso.VETERINARIO);

    String[] campos = {"idMascota", "idVeterinario", "motivo",
        "diagnostico", "tratamiento", "peso", "observaciones"};

    boolean reenviado = request.getAttribute("error") != null;

    String filtroTexto = Util.limpiar(request.getParameter("mascota"));
    int filtroMascota = filtroTexto.matches("\\d{1,9}")
            ? Integer.parseInt(filtroTexto) : 0;

    Map<String, String> d = new HashMap<>();
    List<String[]> mascotas = new ArrayList<>();
    List<String[]> veterinarios = new ArrayList<>();
    List<String[]> registros = new ArrayList<>();
    boolean cargaFallida = false;

    if (reenviado) {
        for (String c : campos) {
            d.put(c, Util.limpiar(request.getParameter(c)));
        }
    } else if (filtroMascota > 0) {
        d.put("idMascota", String.valueOf(filtroMascota));
    }

    String sqlLista =
            "SELECT h.FechaConsulta, m.IdMascota, m.Nombre, "
            + "v.NombreCompleto, h.Motivo, h.Diagnostico, "
            + "h.Tratamiento, h.PesoRegistrado "
            + "FROM HistorialClinico h "
            + "INNER JOIN Mascotas m ON m.IdMascota = h.IdMascota "
            + "INNER JOIN Veterinarios v ON v.IdVeterinario = h.IdVeterinario "
            + (filtroMascota > 0 ? "WHERE h.IdMascota = ? " : "")
            + "ORDER BY h.FechaConsulta DESC";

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
                    java.math.BigDecimal peso =
                            rs.getBigDecimal("PesoRegistrado");

                    registros.add(new String[] {
                        Util.fechaHora(rs.getTimestamp("FechaConsulta")),
                        String.valueOf(rs.getInt("IdMascota")),
                        rs.getString("Nombre"),
                        rs.getString("NombreCompleto"),
                        rs.getString("Motivo"),
                        rs.getString("Diagnostico"),
                        rs.getString("Tratamiento"),
                        peso == null ? null : peso.toPlainString() + " kg"
                    });
                }
            }
        }

    } catch (SQLException e) {
        cargaFallida = true;
        application.log("Error al cargar el historial clinico", e);
    }

    String mascotaActual = d.get("idMascota");
    String vetActual = d.get("idVeterinario");
%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>PawCare | Historial clínico</title>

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
                No se pudo cargar el historial clínico.
            </div>
        <% } %>

        <% if (puedeRegistrar) { %>
        <section class="panel-formulario">

            <h2>Nueva nota clínica</h2>
            <p class="nota">
                Las notas no se pueden borrar. Si hay un error,
                registra una nota nueva que lo aclare.
            </p>

            <form action="${pageContext.request.contextPath}/HistorialServlet"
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
                        <label for="peso">Peso en la consulta (kg)</label>
                        <input type="number" id="peso" name="peso"
                               step="0.01" min="0.01"
                               value="<%= Util.esc(d.get("peso")) %>">
                    </div>

                    <div class="campo-form ancho-completo">
                        <label for="motivo">Motivo de la consulta *</label>
                        <input type="text" id="motivo" name="motivo"
                               maxlength="250" required
                               value="<%= Util.esc(d.get("motivo")) %>">
                    </div>

                    <div class="campo-form ancho-completo">
                        <label for="diagnostico">Diagnóstico *</label>
                        <textarea id="diagnostico" name="diagnostico"
                                  maxlength="500" required><%= Util.esc(d.get("diagnostico")) %></textarea>
                    </div>

                    <div class="campo-form ancho-completo">
                        <label for="tratamiento">Tratamiento</label>
                        <textarea id="tratamiento" name="tratamiento"
                                  maxlength="500"><%= Util.esc(d.get("tratamiento")) %></textarea>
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
                        Guardar nota
                    </button>
                </div>

            </form>
        </section>
        <% } %>

        <section class="tabla-contenedor">

            <div class="tabla-encabezado">
                <div>
                    <h2>Registros clínicos</h2>
                    <p><%= filtroMascota > 0
                            ? "Mostrando una sola mascota"
                            : "Todas las consultas, de la más reciente a la más antigua" %></p>
                </div>

                <div class="buscador">
                    <i class="fa-solid fa-magnifying-glass"></i>
                    <input type="text" id="buscarHistorial"
                           placeholder="Buscar en el historial..."
                           onkeyup="filtrarTabla('buscarHistorial', 'tablaHistorial')">
                </div>
            </div>

            <% if (filtroMascota > 0) { %>
            <div class="filtros">
                <a href="${pageContext.request.contextPath}/historial.jsp">Ver todas las mascotas</a>
            </div>
            <% } %>

            <div class="tabla-responsive">
                <table class="tabla-datos" id="tablaHistorial">
                    <thead>
                        <tr>
                            <th>Fecha</th>
                            <th>Mascota</th>
                            <th>Veterinario</th>
                            <th>Motivo</th>
                            <th>Diagnóstico</th>
                            <th>Tratamiento</th>
                            <th>Peso</th>
                        </tr>
                    </thead>
                    <tbody>
                    <% if (registros.isEmpty()) { %>
                        <tr class="fila-vacia">
                            <td colspan="7" class="sin-registros">
                                <i class="fa-solid fa-notes-medical"></i>
                                No hay registros clínicos.
                            </td>
                        </tr>
                    <% } %>
                    <% for (String[] r : registros) { %>
                        <tr>
                            <td><strong><%= Util.esc(r[0]) %></strong></td>
                            <td>
                                <a href="${pageContext.request.contextPath}/mascota_detalle.jsp?id=<%= r[1] %>">
                                    <%= Util.esc(r[2]) %>
                                </a>
                            </td>
                            <td><%= Util.esc(r[3]) %></td>
                            <td><%= Util.esc(r[4]) %></td>
                            <td><%= Util.esc(r[5]) %></td>
                            <td><%= Util.esc(Util.guion(r[6])) %></td>
                            <td><%= Util.esc(Util.guion(r[7])) %></td>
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
