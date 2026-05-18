import { useState } from "react";
import { useVault } from "./hooks/useVault";

export default function App() {
  const [amount, setAmount] = useState("100");
  const vault = useVault();

  return (
    <>
      <header className="header">
        <div>
          <h1>YieldVault</h1>
          <p className="status">Upgradeable DeFi yield protocol</p>
        </div>
        <div style={{ display: "flex", gap: "0.5rem", alignItems: "center" }}>
          <span className="badge">UUPS · EIP-2612</span>
          {!vault.account ? (
            <button className="btn-primary" onClick={vault.connect}>
              Connect Wallet
            </button>
          ) : (
            <span className="mono">{vault.account.slice(0, 6)}…{vault.account.slice(-4)}</span>
          )}
        </div>
      </header>

      {!vault.configured && (
        <p className="status error card">
          Set VITE_VAULT_ADDRESS and VITE_STAKING_TOKEN_ADDRESS in frontend/.env after deployment.
        </p>
      )}

      <div className="grid">
        <div className="card">
          <p className="stat-label">Wallet balance</p>
          <p className="stat-value">{Number(vault.balance).toFixed(4)} STK</p>
        </div>
        <div className="card">
          <p className="stat-label">Staked</p>
          <p className="stat-value">{Number(vault.staked).toFixed(4)} STK</p>
        </div>
        <div className="card">
          <p className="stat-label">Pending rewards</p>
          <p className="stat-value">{Number(vault.pending).toFixed(6)} RWD</p>
        </div>
        <div className="card">
          <p className="stat-label">APR</p>
          <p className="stat-value">{vault.apr}%</p>
        </div>
      </div>

      <div className="card">
        <label htmlFor="amount">Amount (STK)</label>
        <input
          id="amount"
          type="number"
          min="0"
          value={amount}
          onChange={(e) => setAmount(e.target.value)}
          disabled={vault.loading}
        />
        <div className="actions">
          <button
            className="btn-primary"
            disabled={!vault.account || vault.loading}
            onClick={() => vault.deposit(amount)}
          >
            Deposit
          </button>
          <button
            className="btn-outline"
            disabled={!vault.account || vault.loading}
            onClick={() => vault.withdraw(amount)}
          >
            Withdraw
          </button>
          <button
            className="btn-outline"
            disabled={!vault.account || vault.loading}
            onClick={vault.claim}
          >
            Claim rewards
          </button>
        </div>
        {vault.status && (
          <p className={`status ${vault.status.includes("failed") ? "error" : ""}`}>
            {vault.status}
          </p>
        )}
      </div>
    </>
  );
}
