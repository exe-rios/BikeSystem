import type { Producto } from '../../../types';
import { usePermisos } from '../../../hooks/usePermisos';
import { formatearMoneda } from '../../../utils/formatters';

interface StockTablaProps {
  productos: Producto[];
  cargando: boolean;
  busqueda?: string;
  onEditar: (p: Producto) => void;
  onEliminar: (id: number, nombre: string) => void;
  onReactivar: (id: number, nombre: string) => void;
}

function formatearPorcentaje(val: number | string | null | undefined): string | null {
  if (val === null || val === undefined || val === '') return null;
  const num = Number(val);
  if (isNaN(num) || !isFinite(num)) return null;
  const pct = num <= 10 ? Math.round(num * 10000) / 100 : Math.round(num * 100) / 100;
  return `+${pct}%`;
}

/** Tabla de productos con columnas claramente delimitadas, precios (Contado, Lista y Revendedor), stock y acciones. */
export function StockTabla({
  productos,
  cargando,
  busqueda,
  onEditar,
  onEliminar,
  onReactivar
}: StockTablaProps) {
  const { puedeEditarProducto, puedeEliminarProducto } = usePermisos();

  const getBadgeDisponibilidad = (p: Producto) => {
    const estado = p.estado_stock || 'optimo';

    if (estado === 'sin_stock') {
      return {
        label: 'Agotado',
        bg: '#fee2e2',
        color: '#991b1b',
        border: '#fca5a5'
      };
    }
    if (estado === 'bajo_stock') {
      return {
        label: 'Reabastecer',
        bg: '#fff7ed',
        color: '#c2410c',
        border: '#fdba74'
      };
    }
    return {
      label: 'Óptimo',
      bg: '#ecfdf5',
      color: '#065f46',
      border: '#a7f3d0'
    };
  };

  const getBadgeCategoria = (tipo: Producto['tipo_prod']) => {
    if (tipo === 'bicicleta') {
      return {
        bg: 'rgba(37, 99, 235, 0.1)',
        color: '#1d4ed8',
        border: 'rgba(37, 99, 235, 0.22)'
      };
    }
    if (tipo === 'accesorio') {
      return {
        bg: 'rgba(124, 58, 237, 0.09)',
        color: '#6d28d9',
        border: 'rgba(124, 58, 237, 0.22)'
      };
    }
    return {
      bg: '#f1f5f9',
      color: '#334155',
      border: '#cbd5e1'
    };
  };

  const thBase: React.CSSProperties = {
    padding: '11px 14px',
    fontSize: '0.75rem',
    fontWeight: '700',
    color: 'var(--texto-mutado)',
    textTransform: 'uppercase',
    letterSpacing: '0.03em',
    whiteSpace: 'nowrap'
  };

  return (
    <div style={{
      backgroundColor: 'var(--bg-tarjeta)',
      border: '1px solid #cbd5e1',
      borderRadius: '12px',
      overflowX: 'auto',
      boxShadow: '0 1px 2px rgba(15, 23, 42, 0.04)'
    }}>
      <table className="tabla-delimitada" style={{ minWidth: '1080px' }}>
        <thead>
          <tr style={{ backgroundColor: 'var(--bg-principal)' }}>
            <th style={{ ...thBase, width: '108px' }}>
              Código / ID
            </th>
            <th style={{ ...thBase, minWidth: '250px' }}>
              Artículo / Especificaciones
            </th>
            <th style={{ ...thBase, width: '104px', textAlign: 'center' }}>
              Categoría
            </th>
            <th style={{ ...thBase, width: '150px', textAlign: 'right' }}>
              <div>Precio Contado</div>
            </th>
            <th style={{ ...thBase, width: '150px', textAlign: 'right', backgroundColor: 'rgba(37, 99, 235, 0.06)', color: '#1e40af' }}>
              <div>Precio Lista</div>
            </th>
            <th style={{ ...thBase, width: '146px', textAlign: 'right', backgroundColor: 'rgba(217, 119, 6, 0.06)', color: '#92400e' }}>
              <div>Precio Revendedor</div>
            </th>
            <th style={{ ...thBase, width: '128px', textAlign: 'center' }}>
              Stock y Estado
            </th>
            <th style={{ ...thBase, width: '136px', textAlign: 'center' }}>
              Acciones
            </th>
          </tr>
        </thead>
        <tbody>
          {cargando ? (
            <tr>
              <td colSpan={8} style={{ padding: '40px', textAlign: 'center', color: 'var(--texto-mutado)' }}>
                Cargando inventario...
              </td>
            </tr>
          ) : productos.length === 0 ? (
            <tr>
              <td colSpan={8} style={{ padding: '40px', textAlign: 'center', color: 'var(--texto-mutado)' }}>
                {busqueda && busqueda.trim() ? (
                  <div>
                    <div style={{ fontWeight: '600', color: 'var(--texto-principal)', marginBottom: '4px', fontSize: '0.95rem' }}>
                      No se encontraron artículos ni bicicletas para &quot;{busqueda}&quot;.
                    </div>
                    <div style={{ fontSize: '0.82rem', color: 'var(--texto-mutado)' }}>
                      Verificá el código, ID, nombre, marca o talle (ej: &quot;0016930&quot;, &quot;8&quot;, &quot;scott&quot; o &quot;talle m&quot;).
                    </div>
                  </div>
                ) : (
                  'No se encontraron artículos con los filtros aplicados.'
                )}
              </td>
            </tr>
          ) : (
            productos.map(p => {
              const esActivo = p.activo !== false;
              const badge = getBadgeDisponibilidad(p);
              const catBadge = getBadgeCategoria(p.tipo_prod);
              const cant = Number(p.cantidad) || 0;
              const min = Number(p.stock_minimo) || 0;

              const precioContadoNum = Number(p.precio) || 0;
              const tieneLista = p.precio_lista !== null && p.precio_lista !== undefined && Number(p.precio_lista) > 0;
              const precioListaNum = tieneLista ? Number(p.precio_lista) : null;
              const pctListaTexto = formatearPorcentaje(p.porcentaje_lista)
                || (precioListaNum && precioContadoNum > 0
                  ? `+${Math.round(((precioListaNum / precioContadoNum) - 1) * 10000) / 100}%`
                  : null);

              const tieneReventa = p.precio_reventa !== null && p.precio_reventa !== undefined && Number(p.precio_reventa) > 0;
              const pctReventaTexto = formatearPorcentaje(p.porcentaje_reventa);
              const pctGananciaTexto = formatearPorcentaje(p.porcentaje_ganancia);

              return (
                <tr
                  key={p.id_producto}
                  style={{
                    backgroundColor: !esActivo ? 'rgba(148, 163, 184, 0.08)' : undefined,
                    opacity: !esActivo ? 0.72 : 1
                  }}
                >
                  {/* 1. Código / ID */}
                  <td style={{ padding: '12px 14px', fontFamily: 'monospace', whiteSpace: 'nowrap' }}>
                    {p.codigo ? (
                      <div style={{ display: 'flex', flexDirection: 'column', gap: '3px' }}>
                        <span
                          style={{ fontWeight: '700', fontSize: '0.82rem', color: 'var(--texto-principal)' }}
                          title={`Código: ${p.codigo}`}
                        >
                          {p.codigo}
                        </span>
                        <span style={{ fontSize: '0.72rem', color: 'var(--texto-mutado)' }}>
                          ID #{p.id_producto}
                        </span>
                      </div>
                    ) : (
                      <span style={{ color: 'var(--texto-mutado)', fontWeight: '700', fontSize: '0.84rem' }}>
                        #{p.id_producto}
                      </span>
                    )}
                  </td>

                  {/* 2. Artículo / Especificaciones */}
                  <td style={{ padding: '12px 14px' }}>
                    <div style={{ display: 'flex', alignItems: 'center', gap: '8px', flexWrap: 'wrap' }}>
                      <span style={{
                        fontWeight: '700',
                        color: esActivo ? 'var(--texto-principal)' : 'var(--texto-mutado)',
                        fontSize: '0.9rem',
                        lineHeight: 1.3
                      }}>
                        {p.nombre}
                      </span>
                      {!esActivo && (
                        <span style={{
                          fontSize: '0.67rem',
                          backgroundColor: '#f1f5f9',
                          color: '#64748b',
                          border: '1px solid #cbd5e1',
                          padding: '1px 6px',
                          borderRadius: '4px',
                          fontWeight: '700'
                        }}>
                          Inactivo
                        </span>
                      )}
                    </div>

                    {(p.marca || p.modelo || p.proveedor_nombre) && (
                      <div style={{
                        fontSize: '0.77rem',
                        color: 'var(--texto-mutado)',
                        marginTop: '4px',
                        display: 'flex',
                        gap: '6px',
                        flexWrap: 'wrap',
                        alignItems: 'center'
                      }}>
                        {(p.marca || p.modelo) && (
                          <span style={{ fontWeight: '500' }}>
                            {[p.marca, p.modelo].filter(Boolean).join(' • ')}
                          </span>
                        )}
                        {p.proveedor_nombre && (
                          <span style={{
                            fontSize: '0.7rem',
                            backgroundColor: 'rgba(13, 148, 136, 0.1)',
                            color: '#0f766e',
                            border: '1px solid rgba(13, 148, 136, 0.22)',
                            padding: '1px 6px',
                            borderRadius: '4px',
                            fontWeight: '600'
                          }}>
                            {p.proveedor_nombre}
                          </span>
                        )}
                      </div>
                    )}

                    {p.tipo_prod === 'bicicleta' && (
                      <div style={{ display: 'flex', alignItems: 'center', gap: '5px', marginTop: '5px', flexWrap: 'wrap' }}>
                        {p.genero && (
                          <span style={{
                            fontSize: '0.69rem',
                            backgroundColor: 'rgba(99, 102, 241, 0.1)',
                            color: '#4f46e5',
                            padding: '1px 6px',
                            borderRadius: '4px',
                            fontWeight: '600'
                          }}>
                            {p.genero.charAt(0).toUpperCase() + p.genero.slice(1)}
                          </span>
                        )}
                        {p.talle && (
                          <span style={{
                            fontSize: '0.69rem',
                            backgroundColor: 'rgba(16, 185, 129, 0.12)',
                            color: '#047857',
                            padding: '1px 6px',
                            borderRadius: '4px',
                            fontWeight: '700',
                            border: '1px solid rgba(16, 185, 129, 0.25)'
                          }}>
                            Talle {p.talle}
                          </span>
                        )}
                        {p.rodado && (
                          <span style={{
                            fontSize: '0.69rem',
                            backgroundColor: 'rgba(59, 130, 246, 0.1)',
                            color: '#1d4ed8',
                            padding: '1px 6px',
                            borderRadius: '4px',
                            fontWeight: '600'
                          }}>
                            Rod. {p.rodado}
                          </span>
                        )}
                        {p.color && (
                          <span style={{ fontSize: '0.71rem', color: 'var(--texto-mutado)' }}>
                            • {p.color}
                          </span>
                        )}
                      </div>
                    )}
                  </td>

                  {/* 3. Categoría */}
                  <td style={{ padding: '12px 10px', textAlign: 'center', whiteSpace: 'nowrap' }}>
                    <span style={{
                      fontSize: '0.73rem',
                      fontWeight: '700',
                      padding: '3px 9px',
                      borderRadius: '6px',
                      textTransform: 'capitalize',
                      backgroundColor: catBadge.bg,
                      color: catBadge.color,
                      border: `1px solid ${catBadge.border}`,
                      display: 'inline-block'
                    }}>
                      {p.tipo_prod}
                    </span>
                  </td>

                  {/* 4. Precio Contado (Público) */}
                  <td
                    style={{
                      padding: '12px 14px',
                      textAlign: 'right',
                      whiteSpace: 'nowrap',
                      fontVariantNumeric: 'tabular-nums'
                    }}
                    title={
                      p.costo_usd !== null && p.costo_usd !== undefined && Number(p.costo_usd) > 0
                        ? `Costo ${p.moneda === 'USD' ? 'USD ' : '$'}${Number(p.costo_usd).toLocaleString('es-AR', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}${pctGananciaTexto ? ` (${pctGananciaTexto})` : ''}`
                        : undefined
                    }
                  >
                    <div style={{ fontWeight: '800', color: 'var(--texto-principal)', fontSize: '0.92rem' }}>
                      {formatearMoneda(p.precio)}
                    </div>
                    {p.moneda === 'USD' && p.precio_usd !== null && p.precio_usd !== undefined ? (
                      <div style={{ fontSize: '0.7rem', color: '#0369a1', fontWeight: '600', marginTop: '3px' }}>
                        USD {Number(p.precio_usd).toLocaleString('es-AR', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}
                        {p.proveedor_cotizacion_dolar ? ` • $${Number(p.proveedor_cotizacion_dolar).toLocaleString('es-AR')}` : ''}
                      </div>
                    ) : p.costo_usd !== null && p.costo_usd !== undefined && Number(p.costo_usd) > 0 ? (
                      <div style={{ fontSize: '0.7rem', color: 'var(--texto-mutado)', fontWeight: '500', marginTop: '3px' }}>
                        Costo ${Number(p.costo_usd).toLocaleString('es-AR', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}
                        {pctGananciaTexto ? ` (${pctGananciaTexto})` : ''}
                      </div>
                    ) : null}
                  </td>

                  {/* 5. Precio Lista */}
                  <td style={{
                    padding: '12px 14px',
                    textAlign: 'right',
                    whiteSpace: 'nowrap',
                    fontVariantNumeric: 'tabular-nums',
                    backgroundColor: 'rgba(37, 99, 235, 0.025)'
                  }}>
                    {precioListaNum !== null ? (
                      <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'flex-end', gap: '3px' }}>
                        <span style={{ fontWeight: '800', color: '#1e40af', fontSize: '0.92rem' }}>
                          {formatearMoneda(precioListaNum)}
                        </span>
                        <div style={{ display: 'flex', alignItems: 'center', gap: '5px', justifyContent: 'flex-end' }}>
                          {pctListaTexto && (
                            <span style={{
                              fontSize: '0.67rem',
                              backgroundColor: 'rgba(37, 99, 235, 0.1)',
                              color: '#1d4ed8',
                              border: '1px solid rgba(37, 99, 235, 0.2)',
                              padding: '1px 5px',
                              borderRadius: '4px',
                              fontWeight: '700'
                            }}>
                              {pctListaTexto}
                            </span>
                          )}
                          {p.moneda === 'USD' && p.precio_lista_usd !== null && p.precio_lista_usd !== undefined && (
                            <span style={{ fontSize: '0.69rem', color: 'var(--texto-mutado)', fontWeight: '600' }}>
                              USD {Number(p.precio_lista_usd).toLocaleString('es-AR', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}
                            </span>
                          )}
                        </div>
                      </div>
                    ) : (
                      <span style={{ fontSize: '0.78rem', color: 'var(--texto-mutado)' }}>
                        Sin definir
                      </span>
                    )}
                  </td>

                  {/* 6. Precio Revendedor (Mayorista) */}
                  <td style={{
                    padding: '12px 14px',
                    textAlign: 'right',
                    whiteSpace: 'nowrap',
                    fontVariantNumeric: 'tabular-nums',
                    backgroundColor: 'rgba(217, 119, 6, 0.025)'
                  }}>
                    {tieneReventa ? (
                      <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'flex-end', gap: '3px' }}>
                        <span style={{ fontWeight: '700', color: '#92400e', fontSize: '0.9rem' }}>
                          {formatearMoneda(p.precio_reventa)}
                        </span>
                        <div style={{ display: 'flex', alignItems: 'center', gap: '5px', justifyContent: 'flex-end' }}>
                          {pctReventaTexto && (
                            <span style={{
                              fontSize: '0.67rem',
                              backgroundColor: 'rgba(217, 119, 6, 0.1)',
                              color: '#b45309',
                              border: '1px solid rgba(217, 119, 6, 0.22)',
                              padding: '1px 5px',
                              borderRadius: '4px',
                              fontWeight: '700'
                            }}>
                              {pctReventaTexto}
                            </span>
                          )}
                          {p.moneda === 'USD' && p.precio_reventa_usd !== null && p.precio_reventa_usd !== undefined && (
                            <span style={{ fontSize: '0.69rem', color: 'var(--texto-mutado)', fontWeight: '600' }}>
                              USD {Number(p.precio_reventa_usd).toLocaleString('es-AR', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}
                            </span>
                          )}
                        </div>
                      </div>
                    ) : p.tipo_prod === 'bicicleta' ? (
                      <span style={{ fontSize: '0.82rem', color: '#94a3b8' }} title="Las bicicletas no utilizan precio mayorista">
                        —
                      </span>
                    ) : (
                      <span style={{ fontSize: '0.78rem', color: 'var(--texto-mutado)' }}>
                        Sin definir
                      </span>
                    )}
                  </td>

                  {/* 7. Stock y Estado */}
                  <td style={{ padding: '12px 12px', textAlign: 'center', whiteSpace: 'nowrap' }}>
                    <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: '5px' }}>
                      <div style={{ display: 'flex', alignItems: 'baseline', gap: '4px', fontVariantNumeric: 'tabular-nums' }}>
                        <span style={{
                          fontWeight: '800',
                          fontSize: '0.92rem',
                          color: cant <= 0 ? '#991b1b' : (min > 0 && cant <= min ? '#c2410c' : 'var(--texto-principal)')
                        }}>
                          {cant} un.
                        </span>
                        <span style={{ fontSize: '0.7rem', color: 'var(--texto-mutado)' }}>
                          {min > 0 ? `(mín ${min})` : ''}
                        </span>
                      </div>
                      <span style={{
                        backgroundColor: badge.bg,
                        color: badge.color,
                        border: `1px solid ${badge.border}`,
                        padding: '2px 9px',
                        borderRadius: '10px',
                        fontSize: '0.7rem',
                        fontWeight: '700',
                        lineHeight: 1.3
                      }}>
                        {badge.label}
                      </span>
                    </div>
                  </td>

                  {/* 8. Acciones */}
                  <td style={{ padding: '12px 12px', textAlign: 'center', whiteSpace: 'nowrap' }}>
                    {!puedeEditarProducto && !puedeEliminarProducto ? (
                      <span style={{ fontSize: '0.76rem', color: 'var(--texto-mutado)', fontStyle: 'italic' }}>
                        Solo lectura
                      </span>
                    ) : (
                      <div style={{ display: 'inline-flex', gap: '6px', justifyContent: 'center', alignItems: 'center' }}>
                        {esActivo ? (
                          <>
                            {puedeEditarProducto && (
                              <button
                                type="button"
                                onClick={() => onEditar(p)}
                                style={{
                                  backgroundColor: 'rgba(37, 99, 235, 0.08)',
                                  color: '#1d4ed8',
                                  border: '1px solid rgba(37, 99, 235, 0.25)',
                                  borderRadius: '6px',
                                  padding: '5px 0',
                                  width: '56px',
                                  textAlign: 'center',
                                  fontSize: '0.76rem',
                                  fontWeight: '600',
                                  cursor: 'pointer'
                                }}
                              >
                                Editar
                              </button>
                            )}

                            {puedeEliminarProducto && (
                              <button
                                type="button"
                                onClick={() => p.id_producto && onEliminar(p.id_producto, p.nombre)}
                                style={{
                                  backgroundColor: 'rgba(220, 38, 38, 0.06)',
                                  color: '#b91c1c',
                                  border: '1px solid rgba(220, 38, 38, 0.22)',
                                  borderRadius: '6px',
                                  padding: '5px 0',
                                  width: '52px',
                                  textAlign: 'center',
                                  fontSize: '0.76rem',
                                  fontWeight: '600',
                                  cursor: 'pointer'
                                }}
                              >
                                Baja
                              </button>
                            )}
                          </>
                        ) : (
                          puedeEliminarProducto ? (
                            <button
                              type="button"
                              onClick={() => p.id_producto && onReactivar(p.id_producto, p.nombre)}
                              style={{
                                backgroundColor: 'rgba(16, 185, 129, 0.08)',
                                color: '#059669',
                                border: '1px solid rgba(16, 185, 129, 0.25)',
                                borderRadius: '6px',
                                padding: '5px 0',
                                width: '114px',
                                textAlign: 'center',
                                fontSize: '0.76rem',
                                fontWeight: '700',
                                cursor: 'pointer'
                              }}
                            >
                              Reactivar
                            </button>
                          ) : (
                            <span style={{ fontSize: '0.76rem', color: 'var(--texto-mutado)', fontStyle: 'italic' }}>
                              Inactivo
                            </span>
                          )
                        )}
                      </div>
                    )}
                  </td>
                </tr>
              );
            })
          )}
        </tbody>
      </table>
    </div>
  );
}
