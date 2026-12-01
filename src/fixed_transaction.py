def process_transaction(user_id, amount, db_connection):
    log_entry = "Start processing"
    status = "pending"
    if amount > 0:
        status = "approved"
        balance = get_balance(user_id)
        new_balance = balance - amount
        update_balance(user_id, new_balance)

    with open('audit_log.txt', 'w') as file:
      file.write("Transaction finished with status: " + status)
    
    return status
