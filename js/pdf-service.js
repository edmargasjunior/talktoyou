/**
 * @file pdf-service.js
 * @project TalkToYou - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description exportação da prancha para PDF
 * @motivation Desenvolvido como produto técnico/científico para o projeto de Mestrado, motivado pela necessidade de fornecer uma solução de CAA 100% local-first, gratuita, personalizável e acessível para famílias, terapeutas e usuários com severas restrições na fala, garantindo total privacidade dos dados através de armazenamento estritamente local (IndexedDB/Dexie).
 */

/**
 * @description Compatibilidade: imprime todas as pranchas (PDF completo segmentado).
 * O fluxo principal da interface passa pelo modal de seleção (app.js), que
 * chama generateBoardPdf com o recorte escolhido.
 * @returns {Promise<void>}
 */
async function exportToPDF() {
    return generateBoardPdf({ scope: "all", packId: null });
}

/**
 * @description Metadados dos pacotes colaborativos recebidos (mesma fonte do app.js).
 * @returns {Array<object>} Lista de pacotes (vazia em qualquer falha de leitura).
 */
function getPdfCollabPacks() {
    try {
        if (typeof getStoredCollabPacks === "function") {
            return getStoredCollabPacks();
        }
        const parsed = JSON.parse(localStorage.getItem("talktoyou_collab_packs") || "[]");
        return Array.isArray(parsed) ? parsed : [];
    } catch (_error) {
        return [];
    }
}

/**
 * @description Plano puro de impressão segmentada: separa as pastas raiz em
 * seções por contexto (casa / terapia / escola), uma seção por pacote recebido.
 * @param {Array<object>} items - Todos os itens do banco.
 * @param {Array<object>} packs - Metadados COLLAB_PACK (rootItemIds atuais).
 * @param {{ scope?: string, packId?: string|null }} [selection] - Recorte escolhido.
 * @returns {Array<{ context: string, pack: object|null, folderIds: Array<number> }>}
 * Seções na ordem casa → terapia → escola, sem seções vazias.
 */
function buildPdfSections(items, packs, selection) {
    const scope = selection && ["all", "home", "therapy", "school"].includes(selection.scope)
        ? selection.scope
        : "all";
    const packId = selection && selection.packId != null ? String(selection.packId) : null;
    const allItems = Array.isArray(items) ? items : [];
    const packList = Array.isArray(packs) ? packs : [];

    const packByRootId = new Map();
    packList.forEach((pack) => {
        (Array.isArray(pack.rootItemIds) ? pack.rootItemIds : []).forEach((id) => {
            packByRootId.set(Number(id), pack);
        });
    });

    const rootFolders = allItems.filter((item) =>
        item &&
        item.type === "folder" &&
        (item.parentId == null ? 0 : Number(item.parentId)) === 0
    );

    const homeFolderIds = [];
    const folderIdsByPackId = new Map();
    rootFolders.forEach((folder) => {
        const pack = packByRootId.get(Number(folder.id));
        if (pack) {
            const key = String(pack.id);
            if (!folderIdsByPackId.has(key)) {
                folderIdsByPackId.set(key, []);
            }
            folderIdsByPackId.get(key).push(Number(folder.id));
        } else {
            homeFolderIds.push(Number(folder.id));
        }
    });

    const sections = [];
    if (scope === "all" || scope === "home") {
        sections.push({ context: "home", pack: null, folderIds: homeFolderIds });
    }

    const appendRoleSections = (originRole, context) => {
        packList
            .filter((pack) => pack.originRole === originRole)
            .filter((pack) => !packId || String(pack.id) === packId)
            .forEach((pack) => {
                sections.push({
                    context,
                    pack,
                    folderIds: folderIdsByPackId.get(String(pack.id)) || []
                });
            });
    };

    if (scope === "all" || scope === "therapy") {
        appendRoleSections("therapist", "therapy");
    }
    if (scope === "all" || scope === "school") {
        appendRoleSections("school", "school");
    }

    return sections.filter((section) => section.folderIds.length > 0);
}

/**
 * @description Título da seção de contexto no cabeçalho da primeira página dela.
 * @param {{ context: string }} section - Seção de buildPdfSections.
 * @returns {string}
 */
function getPdfSectionTitle(section) {
    const fallback = {
        home: "Prancha Pessoal / Em Casa",
        therapy: "Prancha da Terapia",
        school: "Prancha da Escola"
    };
    const key = {
        home: "printBoard.sectionHome",
        therapy: "printBoard.sectionTherapy",
        school: "printBoard.sectionSchool"
    }[section.context] || "printBoard.sectionHome";

    return typeof getText === "function"
        ? (getText(key) || fallback[section.context] || fallback.home)
        : (fallback[section.context] || fallback.home);
}

/**
 * @description Subtítulo da seção: identifica terapeuta/especialidade ou escola/professor.
 * @param {{ context: string, pack: object|null }} section - Seção de buildPdfSections.
 * @returns {string} Vazio na seção pessoal.
 */
function getPdfSectionSubtitle(section) {
    if (!section.pack) {
        return "";
    }
    const author = String(section.pack.authorName || "").trim();
    const institution = String(section.pack.institutionOrSpecialty || "").trim();
    return institution ? `${author} · ${institution}` : author;
}

/**
 * @description Cabeçalho da primeira página de uma seção: faixa do contexto,
 * nome da pasta logo abaixo e identificação do pacote (autor · instituição).
 * @param {import('jspdf').jsPDF} doc - Instância do documento PDF.
 * @param {object} section - Seção de buildPdfSections.
 * @param {string} folderTitle - Nome da pasta (já traduzido).
 * @returns {void}
 */
function drawPdfSectionHeader(doc, section, folderTitle) {
    drawPdfHeader(doc, getPdfSectionTitle(section));

    doc.setFontSize(13);
    doc.setFont("Helvetica", "bold");
    doc.setTextColor(0);
    doc.text(String(folderTitle || "").toUpperCase().slice(0, 40), 105, 37, { align: "center" });

    const subtitle = getPdfSectionSubtitle(section);
    if (subtitle) {
        doc.setFontSize(10);
        doc.setFont("Helvetica", "normal");
        doc.text(subtitle.slice(0, 70), 105, 43, { align: "center" });
    }
}

/**
 * @description Gera o PDF da prancha no recorte escolhido (segmentado por contexto).
 * Regra obrigatória: cada pasta começa em página própria e a transição entre
 * contextos sempre passa por doc.addPage() explícito — nunca dois contextos
 * dividem a mesma página.
 * @param {{ scope?: string, packId?: string|null }} [selection] - Recorte do modal de impressão.
 * @returns {Promise<void>} Resolve após salvar o arquivo; retorno antecipado se não houver pastas.
 * @throws {Error} Não propaga; exibe alert ao usuário em falhas gerais.
 */
async function generateBoardPdf(selection = { scope: "all", packId: null }) {
    const menu = document.getElementById("side-menu");

    if (typeof toggleMenu === "function" && menu && menu.classList.contains("open")) {
        toggleMenu();
    }

    try {
        if (!window.jspdf || !window.jspdf.jsPDF) {
            throw new Error("Biblioteca jsPDF não carregada.");
        }

        const { jsPDF } = window.jspdf;
        const doc = new jsPDF();

        const allItems = await db.items.toArray();
        const sections = buildPdfSections(allItems, getPdfCollabPacks(), selection);

        if (sections.length === 0) {
            alert(typeof getText === "function"
                ? (getText("printBoard.noContent") || getText("messages.pdfNeedFolder"))
                : "Crie uma pasta antes de imprimir.");
            return;
        }

        const itemsById = new Map(allItems.map((item) => [Number(item.id), item]));
        const childrenByParent = new Map();
        allItems.forEach((item) => {
            const parentId = item.parentId == null ? 0 : Number(item.parentId);
            if (!childrenByParent.has(parentId)) {
                childrenByParent.set(parentId, []);
            }
            childrenByParent.get(parentId).push(item);
        });

        let isFirstPage = true;

        for (const section of sections) {
            for (let folderIndex = 0; folderIndex < section.folderIds.length; folderIndex++) {
                const currentFolder = itemsById.get(section.folderIds[folderIndex]);
                if (!currentFolder) {
                    continue;
                }

                // Quebra de página obrigatória entre pastas e, sobretudo, entre
                // o fim de um contexto e o início do próximo (nova seção).
                if (!isFirstPage) {
                    doc.addPage();
                }
                isFirstPage = false;

                const folderTitle = getPdfLabel(currentFolder);
                const isSectionStart = folderIndex === 0;

                if (isSectionStart) {
                    drawPdfSectionHeader(doc, section, folderTitle);
                } else {
                    drawPdfHeader(doc, folderTitle);
                }

                const subcards = childrenByParent.get(Number(currentFolder.id)) || [];
                await drawCardsGrid(doc, subcards, folderTitle, isSectionStart ? 50 : 40);
            }
        }

        const lang = window.TalkToYouI18n
            ? TalkToYouI18n.getCurrentLanguage()
            : "pt-BR";
        const scopeSuffix = selection && selection.scope && selection.scope !== "all"
            ? `_${selection.scope}`
            : "";

        doc.save(`Prancha_TalkToYou${scopeSuffix}_${lang}.pdf`);
    } catch (error) {
        console.error("Erro crítico durante a geração do documento PDF:", error);
        alert(typeof getText === "function" ? getText("messages.pdfError") : "Erro ao gerar PDF.");
    }
}

/**
 * @description Retorna o rótulo do item para o PDF (traduzido para oficiais, preservado para personalizados).
 * @param {object|null|undefined} item - Card ou pasta do IndexedDB.
 * @returns {string} Texto a imprimir abaixo do ícone.
 */
function getPdfLabel(item) {
    if (typeof window.getDisplayLabel === "function") {
        return window.getDisplayLabel(item);
    }

    return item && item.label ? item.label : "";
}

/**
 * @description Desenha faixa amarela de cabeçalho com título da pasta na página atual do jsPDF.
 * @param {import('jspdf').jsPDF} doc - Instância do documento PDF.
 * @param {string} title - Nome da pasta (já traduzido).
 * @param {boolean} [continuation=false] - Se true, acrescenta sufixo (CONT.) na página de continuação.
 * @returns {void}
 */
function drawPdfHeader(doc, title, continuation = false) {
    const finalTitle = continuation ? `${title.toUpperCase()} (CONT.)` : title.toUpperCase();

    doc.setFillColor(255, 255, 0);
    doc.rect(10, 10, 190, 20, "F");

    doc.setFontSize(continuation ? 18 : 22);
    doc.setFont("Helvetica", "bold");
    doc.setTextColor(0);

    doc.text(finalTitle, 105, 23, { align: "center" });
}

/**
 * @description Posiciona grade de cards no PDF com quebra de página e cabeçalho de continuação quando necessário.
 * @param {import('jspdf').jsPDF} doc - Instância do documento PDF.
 * @param {Array<object>} subcards - Filhos diretos da pasta (Promise Dexie já resolvida).
 * @param {string} folderTitle - Título para páginas de continuação.
 * @returns {Promise<void>}
 */
async function drawCardsGrid(doc, subcards, folderTitle, startY = 40) {
    let currentX = 15;
    let currentY = startY;

    const cardWidth = 40;
    const cardHeight = 45;
    const horizontalGap = 5;
    const verticalGap = 5;

    for (const subcard of subcards) {
        const translatedLabel = getPdfLabel(subcard);

        drawCardBorder(doc, currentX, currentY, cardWidth, cardHeight);
        drawCardText(doc, translatedLabel, currentX, currentY, cardWidth);

        await drawCardImage(doc, subcard, translatedLabel, currentX, currentY);

        currentX += cardWidth + horizontalGap;

        if (currentX > 165) {
            currentX = 15;
            currentY += cardHeight + verticalGap;
        }

        if (currentY > 240) {
            doc.addPage();
            drawPdfHeader(doc, folderTitle, true);

            currentX = 15;
            currentY = 40;
        }
    }
}

/**
 * @description Desenha borda retangular amarela de um card na grade do PDF.
 * @param {import('jspdf').jsPDF} doc - Instância do documento PDF.
 * @param {number} x - Coordenada X em mm.
 * @param {number} y - Coordenada Y em mm.
 * @param {number} width - Largura do card em mm.
 * @param {number} height - Altura do card em mm.
 * @returns {void}
 */
function drawCardBorder(doc, x, y, width, height) {
    doc.setDrawColor(255, 255, 0);
    doc.setLineWidth(1);
    doc.rect(x, y, width, height);
}

/**
 * @description Imprime rótulo do card centralizado na faixa superior da célula (máx. 22 caracteres).
 * @param {import('jspdf').jsPDF} doc - Instância do documento PDF.
 * @param {string} label - Texto já traduzido ou personalizado.
 * @param {number} x - Coordenada X da célula em mm.
 * @param {number} y - Coordenada Y da célula em mm.
 * @param {number} width - Largura da célula em mm.
 * @returns {void}
 */
function drawCardText(doc, label, x, y, width) {
    doc.setFontSize(10);
    doc.setFont("Helvetica", "bold");
    doc.setTextColor(0);

    const finalLabel = String(label || "").toUpperCase().slice(0, 22);

    doc.text(finalLabel, x + (width / 2), y + 5, { align: "center" });
}

/**
 * @description Incorpora imagem do card (foto, SVG placeholder ou JPEG/PNG) na área visual do PDF.
 * @param {import('jspdf').jsPDF} doc - Instância do documento PDF.
 * @param {object} item - Card do IndexedDB.
 * @param {string} translatedLabel - Rótulo para resolver placeholder visual.
 * @param {number} x - Coordenada X da célula em mm.
 * @param {number} y - Coordenada Y da célula em mm.
 * @returns {Promise<void>} Resolve após addImage ou silenciosamente se não houver imagem.
 */
async function drawCardImage(doc, item, translatedLabel, x, y) {
    let imageBase64 = null;

    if (typeof window.getCardVisualImage === "function") {
        imageBase64 = window.getCardVisualImage(item, translatedLabel);
    } else {
        imageBase64 = item.image
            || (typeof getPlaceholderImage === "function" ? getPlaceholderImage(translatedLabel) : null);
    }

    if (!imageBase64) return;

    try {
        if (imageBase64.startsWith("data:image/svg+xml")) {
            const pngDataUrl = await convertSvgDataUrlToPng(imageBase64);
            doc.addImage(pngDataUrl, "PNG", x + 5, y + 8, 30, 30);
            return;
        }

        const format = imageBase64.startsWith("data:image/png") ? "PNG" : "JPEG";
        doc.addImage(imageBase64, format, x + 5, y + 8, 30, 30);
    } catch (error) {
        console.warn("Falha ao renderizar imagem no PDF para o item:", item.label, error);
    }
}

/**
 * @description Converte data URL SVG em PNG rasterizado via canvas para compatibilidade com jsPDF.
 * @param {string} svgDataUrl - Data URL data:image/svg+xml.
 * @returns {Promise<string>} Data URL PNG (image/png).
 * @throws {Event|Error} Rejeita a Promise se o carregamento da imagem SVG falhar (onerror).
 */
function convertSvgDataUrlToPng(svgDataUrl) {
    return new Promise((resolve, reject) => {
        const temporaryImage = new Image();

        /**
         * @description Callback onload: desenha SVG no canvas 300×300 e exporta PNG.
         * @returns {void}
         */
        temporaryImage.onload = function() {
            const temporaryCanvas = document.createElement("canvas");

            temporaryCanvas.width = 300;
            temporaryCanvas.height = 300;

            const temporaryContext = temporaryCanvas.getContext("2d");

            temporaryContext.drawImage(temporaryImage, 0, 0, 300, 300);

            resolve(temporaryCanvas.toDataURL("image/png"));
        };

        temporaryImage.onerror = reject;
        temporaryImage.src = svgDataUrl;
    });
}
