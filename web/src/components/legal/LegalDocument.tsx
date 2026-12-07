// 처리방침 · 동의서를 그대로 보여 주는 읽기 전용 화면 조각. 문구는 lib/legal.ts 에 있습니다.
import { CONSENT_TEXT } from "@/lib/brand";
import { LEGAL_NOTICE, LEGAL_VERSION, type LegalDoc } from "@/lib/legal";

export function LegalDocument({ doc }: { doc: LegalDoc }) {
  return (
    <article className="mx-auto max-w-3xl space-y-6 pb-8">
      <header className="space-y-3 border-b border-line pb-5 pt-2">
        <p role="note" className="rounded-card border border-line bg-sticker px-4 py-3 text-sm font-bold text-sticker-ink">
          {LEGAL_NOTICE}
        </p>
        <h1 className="break-keep font-display text-4xl font-medium tracking-[-0.02em] md:text-5xl">{doc.title}</h1>
        <p className="text-sm text-muted">{CONSENT_TEXT.docVersion(LEGAL_VERSION)}</p>
      </header>

      {doc.sections.map((section) => (
        <section key={section.title} className="space-y-2">
          <h2 className="text-lg font-bold">{section.title}</h2>
          {section.body?.map((text) => (
            <p key={text} className="break-keep text-sm leading-relaxed">
              {text}
            </p>
          ))}
          {section.table && (
            <div className="overflow-x-auto">
              <table className="w-full min-w-[32rem] border-collapse text-left text-sm">
                <thead>
                  <tr>
                    {section.table.head.map((cell) => (
                      <th key={cell} className="border-b border-ink px-2 py-2 font-bold">
                        {cell}
                      </th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {section.table.rows.map((row) => (
                    <tr key={row.join("|")} className="align-top">
                      {row.map((cell) => (
                        <td key={cell} className="break-keep border-b border-line px-2 py-2">
                          {cell}
                        </td>
                      ))}
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
          {section.after?.map((text) => (
            <p key={text} className="break-keep text-sm leading-relaxed">
              {text}
            </p>
          ))}
          {section.items && (
            <ul className="list-disc space-y-1 pl-5 text-sm leading-relaxed">
              {section.items.map((text) => (
                <li key={text} className="break-keep">
                  {text}
                </li>
              ))}
            </ul>
          )}
        </section>
      ))}
    </article>
  );
}
