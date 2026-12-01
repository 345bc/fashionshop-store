"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import type { ReactNode } from "react";
import styles from "./ErrorPage.module.css";

export default function ErrorPage({ status, title, description, children }: {
  status?: number;
  title: string;
  description: string;
  children?: ReactNode;
}) {
  const router = useRouter();

  function goBack() {
    if (window.history.length > 1) router.back();
    else router.push("/");
  }

  return (
    <main className={styles.page} aria-labelledby="error-page-title">
      <div className={styles.content}>
        {status ? <p className={styles.code}>{status}</p> : null}
        <h1 id="error-page-title" className={styles.title}>{title}</h1>
        <p className={styles.description}>{description}</p>
        <div className={styles.actions}>
          {children ?? <button type="button" onClick={goBack}>Quay lại</button>}
          <Link href="/">Về trang chủ</Link>
        </div>
      </div>
    </main>
  );
}
