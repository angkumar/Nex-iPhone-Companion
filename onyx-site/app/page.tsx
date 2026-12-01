import { Navbar } from "@/components/Navbar";
import { Hero } from "@/components/Hero";
import { NovaSection } from "@/components/NovaSection";
import { Features } from "@/components/Features";
import { Privacy } from "@/components/Privacy";
import { About } from "@/components/About";
import { Footer } from "@/components/Footer";
import { siteDescription, siteName, siteUrl } from "@/lib/site";

const structuredData = {
  "@context": "https://schema.org",
  "@type": "SoftwareApplication",
  name: siteName,
  applicationCategory: "ProductivityApplication",
  operatingSystem: "iOS 18 or later",
  description: siteDescription,
  url: siteUrl,
};

export default function HomePage() {
  return (
    <>
      <Navbar />
      <main id="main">
        <Hero />
        <NovaSection />
        <Features />
        <Privacy />
        <About />
      </main>
      <Footer />

      <script
        type="application/ld+json"
        // Static, developer-authored JSON-LD.
        dangerouslySetInnerHTML={{ __html: JSON.stringify(structuredData) }}
      />
    </>
  );
}
